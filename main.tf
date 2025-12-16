# ─────────────────────────────────────────────────────────────
# Root Module - Main Configuration
# Orchestrates all child modules
# ─────────────────────────────────────────────────────────────

terraform {
  required_version = ">= 1.5"
  required_providers {
    azurerm = {
      source  = "hashicorp/azurerm"
      version = "~> 4.0"
    }
    random = {
      source  = "hashicorp/random"
      version = "~> 3.5"
    }
  }

  # Uncomment and configure for remote state management
  # backend "azurerm" {
  #   resource_group_name  = "rg-terraform-state"
  #   storage_account_name = "tfstate<hash>"
  #   container_name       = "tfstate"
  #   key                  = "prod.terraform.tfstate"
  # }
}

provider "azurerm" {
  subscription_id = "1320588e-c9ad-4948-9087-715adc58fa4c"
  
  features {
    key_vault {
      purge_soft_delete_on_destroy = false
    }
  }
}

# Generate unique suffix for globally unique resource names
resource "random_string" "unique" {
  length  = 4
  special = false
  lower   = true
  numeric = true
}

# Data source: Current Azure client context
data "azurerm_client_config" "current" {}

# Local computed values
locals {
  name_prefix            = "${var.project_name}-${var.environment}"
  unique_suffix          = random_string.unique.result
  resource_group_name    = "rg-${local.name_prefix}"
  is_prod                = var.environment == "prod"
  
  common_tags = merge(
    var.tags,
    {
      Environment = var.environment
      Project     = var.project_name
      Region      = var.azure_region
    }
  )
}

# Create Resource Group
resource "azurerm_resource_group" "main" {
  name       = local.resource_group_name
  location   = var.azure_region
  tags       = local.common_tags
}

# ─────────────────────────────────────────────────────────────
# Module: Networking (VNet, Subnets, NSGs, Private Endpoints)
# ─────────────────────────────────────────────────────────────
module "networking" {
  source = "./modules/networking"

  environment            = var.environment
  project_name           = var.project_name
  resource_group_name    = azurerm_resource_group.main.name
  azure_region           = var.azure_region
  tags                   = local.common_tags
  
  vnet_address_space     = ["10.0.0.0/16"]
  subnet_configs = {
    function_app = {
      address_prefixes = ["10.0.1.0/24"]
      service_endpoints = ["Microsoft.Storage", "Microsoft.CosmosDB", "Microsoft.KeyVault"]
    }
    private_endpoints = {
      address_prefixes = ["10.0.2.0/24"]
      service_endpoints = []
    }
  }
  
  enable_flow_logs = var.enable_monitoring
  
  depends_on = [azurerm_resource_group.main]
}

# ─────────────────────────────────────────────────────────────
# Module: Key Vault (Secrets Management)
# ─────────────────────────────────────────────────────────────
module "key_vault" {
  source = "./modules/key_vault"

  environment         = var.environment
  project_name        = var.project_name
  resource_group_name = azurerm_resource_group.main.name
  azure_region        = var.azure_region
  tags                = local.common_tags
  
  key_vault_name      = "kv-${local.name_prefix}-${local.unique_suffix}"
  tenant_id           = data.azurerm_client_config.current.tenant_id
  
  enable_private_endpoint   = var.enable_private_endpoints
  private_endpoint_subnet_id = module.networking.subnets["private_endpoints"].id
  
  enable_monitoring          = var.enable_monitoring
  log_analytics_workspace_id = var.enable_monitoring ? module.monitoring[0].log_analytics_workspace_id : null
  
  depends_on = [azurerm_resource_group.main]
}

# ─────────────────────────────────────────────────────────────
# Module: Cosmos DB (Employee Database)
# ─────────────────────────────────────────────────────────────
module "cosmos_db" {
  source = "./modules/cosmos_db"

  environment         = var.environment
  project_name        = var.project_name
  resource_group_name = azurerm_resource_group.main.name
  azure_region        = var.azure_region
  tags                = local.common_tags
  
  cosmos_account_name = "cosmos-${local.name_prefix}-${local.unique_suffix}"
  database_name       = "employeedb"
  container_name      = "employees"
  partition_key_path  = "/departmentId"
  throughput          = var.cosmos_db_throughput
  enable_autoscale    = var.enable_autoscale
  
  enable_private_endpoint   = var.enable_private_endpoints
  private_endpoint_subnet_id = module.networking.subnets["private_endpoints"].id
  
  enable_monitoring          = var.enable_monitoring
  log_analytics_workspace_id = var.enable_monitoring ? module.monitoring[0].log_analytics_workspace_id : null
  
  depends_on = [azurerm_resource_group.main]
}

# ─────────────────────────────────────────────────────────────
# Module: Monitoring (Application Insights, Log Analytics)
# ─────────────────────────────────────────────────────────────
module "monitoring" {
  count  = var.enable_monitoring ? 1 : 0
  source = "./modules/monitoring"

  environment         = var.environment
  project_name        = var.project_name
  resource_group_name = azurerm_resource_group.main.name
  azure_region        = var.azure_region
  tags                = local.common_tags
  
  log_analytics_workspace_name = "law-${local.name_prefix}"
  application_insights_name    = "appi-${local.name_prefix}"
  log_retention_days           = var.log_retention_days
  
  depends_on = [azurerm_resource_group.main]
}

# ─────────────────────────────────────────────────────────────
# Module: Function App (Middle Layer - API)
# ─────────────────────────────────────────────────────────────
module "function_app" {
  source = "./modules/function_app"

  environment         = var.environment
  project_name        = var.project_name
  resource_group_name = azurerm_resource_group.main.name
  azure_region        = var.azure_region
  tags                = local.common_tags
  
  function_app_name        = "func-${local.name_prefix}-${local.unique_suffix}"
  # storage account name <= 24 chars)
  storage_account_name     = "st${substr(replace(local.name_prefix, "-", ""), 0, 16)}${local.unique_suffix}" 
  app_service_plan_name    = "asp-${local.name_prefix}"
  
  runtime              = var.function_app_runtime
  runtime_version      = var.function_app_runtime_version
  
  # Networking
  subnet_id                      = module.networking.subnets["function_app"].id
  enable_private_endpoint        = var.enable_private_endpoints
  private_endpoint_subnet_id     = module.networking.subnets["private_endpoints"].id
  
  # Cosmos DB Connection
  cosmos_endpoint      = module.cosmos_db.cosmos_endpoint_for_function_app
  cosmos_database_name = module.cosmos_db.database_name
  cosmos_container_name = module.cosmos_db.container_name
  
  # Key Vault
  key_vault_id = module.key_vault.key_vault_id
  
  # Monitoring
  enable_monitoring         = var.enable_monitoring
  log_analytics_workspace_id = var.enable_monitoring ? module.monitoring[0].log_analytics_workspace_id : null
  
  depends_on = [
    azurerm_resource_group.main,
    module.networking,
    module.cosmos_db,
    module.key_vault,
    module.monitoring
  ]
}

# ─────────────────────────────────────────────────────────────
# Module: Static Web App (Frontend - React/Angular SPA)
# ─────────────────────────────────────────────────────────────
module "static_web_app" {
  source = "./modules/static_web_app"

  environment         = var.environment
  project_name        = var.project_name
  resource_group_name = azurerm_resource_group.main.name
  azure_region        = var.azure_region
  tags                = local.common_tags
  
  static_web_app_name      = "swa-${local.name_prefix}"
  function_app_url         = module.function_app.function_app_url
  
  enable_monitoring         = var.enable_monitoring
  log_analytics_workspace_id = var.enable_monitoring ? module.monitoring[0].log_analytics_workspace_id : null
  
  depends_on = [azurerm_resource_group.main, module.function_app]
}

# ─────────────────────────────────────────────────────────────
# RBAC: Grant Cosmos DB access to Function App
# ─────────────────────────────────────────────────────────────
resource "azurerm_role_assignment" "function_app_cosmos_access" {
  scope              = module.cosmos_db.account_id
  role_definition_name = "Cosmos DB Built-in Data Contributor"
  principal_id       = module.function_app.identity_principal_id

  depends_on = [module.function_app, module.cosmos_db]
}

# ─────────────────────────────────────────────────────────────
# RBAC: Grant Key Vault access to Function App
# ─────────────────────────────────────────────────────────────
resource "azurerm_role_assignment" "function_app_keyvault_access" {
  scope              = module.key_vault.key_vault_id
  role_definition_name = "Key Vault Secrets User"
  principal_id       = module.function_app.identity_principal_id

  depends_on = [module.function_app, module.key_vault]
}
