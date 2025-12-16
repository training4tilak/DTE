# ─────────────────────────────────────────────────────────────
# Function App Module - Main Configuration
# ─────────────────────────────────────────────────────────────

terraform {
  required_providers {
    azurerm = {
      source  = "hashicorp/azurerm"
      version = "~> 4.0"
    }
  }
}

data "azurerm_resource_group" "rg" {
  name = var.resource_group_name
}

data "azurerm_client_config" "current" {}

# ─────────────────────────────────────────────────────────────
# Storage Account (Required for Function App state)
# ─────────────────────────────────────────────────────────────
resource "azurerm_storage_account" "function_app" {
  name                     = var.storage_account_name
  resource_group_name      = data.azurerm_resource_group.rg.name
  location                 = data.azurerm_resource_group.rg.location
  account_tier             = "Standard"
  account_replication_type = "GRS"

  https_traffic_only_enabled       = true
  min_tls_version                  = "TLS1_${substr(var.minimum_tls_version, 2, -1)}"
  shared_access_key_enabled        = false
  public_network_access_enabled    = false

  tags = var.tags

  depends_on = [data.azurerm_resource_group.rg]
}

# ─────────────────────────────────────────────────────────────
# App Service Plan
# ─────────────────────────────────────────────────────────────
resource "azurerm_service_plan" "function_app" {
  name                = var.app_service_plan_name
  location            = data.azurerm_resource_group.rg.location
  resource_group_name = data.azurerm_resource_group.rg.name
  os_type             = "Linux"
  sku_name            = "EP1"

  tags = var.tags

  depends_on = [data.azurerm_resource_group.rg]
}

# ─────────────────────────────────────────────────────────────
# Function App
# ─────────────────────────────────────────────────────────────
resource "azurerm_linux_function_app" "main" {
  name                       = var.function_app_name
  location                   = data.azurerm_resource_group.rg.location
  resource_group_name        = data.azurerm_resource_group.rg.name
  service_plan_id            = azurerm_service_plan.function_app.id
  storage_account_name       = azurerm_storage_account.function_app.name
  storage_account_access_key = azurerm_storage_account.function_app.primary_access_key

  site_config {
    application_stack {
      python_version = var.runtime == "python" ? var.runtime_version : null
      node_version   = var.runtime == "node" ? var.runtime_version : null
      dotnet_version = var.runtime == "dotnet" ? var.runtime_version : null
    }

    minimum_tls_version = var.minimum_tls_version
    use_32_bit_worker = false
    http2_enabled = true
  }

  https_only = true
  virtual_network_subnet_id = var.subnet_id

  identity {
    type = "SystemAssigned"
  }

  app_settings = merge(
    {
      FUNCTIONS_EXTENSION_VERSION = "~4"
      FUNCTIONS_WORKER_RUNTIME    = var.runtime
      CosmosDbEndpoint            = var.cosmos_endpoint
      CosmosDbDatabaseName        = var.cosmos_database_name
      CosmosDbContainerName       = var.cosmos_container_name
      KeyVaultUri                 = "https://${split("/", var.key_vault_id)[8]}.vault.azure.net/"
    },
    var.app_settings
  )

  public_network_access_enabled = var.enable_public_network_access

  tags = var.tags

  depends_on = [
    azurerm_service_plan.function_app,
    azurerm_storage_account.function_app
  ]
}

# ─────────────────────────────────────────────────────────────
# Private Endpoint
# ─────────────────────────────────────────────────────────────
resource "azurerm_private_endpoint" "function_app" {
  count = var.enable_private_endpoint ? 1 : 0

  name                = "pe-func-${var.project_name}-${var.environment}"
  location            = data.azurerm_resource_group.rg.location
  resource_group_name = data.azurerm_resource_group.rg.name
  subnet_id           = var.private_endpoint_subnet_id

  private_service_connection {
    name                           = "psc-func-${var.project_name}-${var.environment}"
    private_connection_resource_id = azurerm_linux_function_app.main.id
    subresource_names              = ["sites"]
    is_manual_connection           = false
  }

  tags = var.tags

  depends_on = [azurerm_linux_function_app.main]
}

# ─────────────────────────────────────────────────────────────
# Application Insights
# ─────────────────────────────────────────────────────────────
resource "azurerm_application_insights" "main" {
  count = var.enable_monitoring ? 1 : 0

  name                = "appi-${var.project_name}-${var.environment}"
  location            = data.azurerm_resource_group.rg.location
  resource_group_name = data.azurerm_resource_group.rg.name
  application_type    = "web"
  workspace_id        = var.log_analytics_workspace_id

  retention_in_days = 30

  tags = var.tags

  depends_on = [data.azurerm_resource_group.rg]
}

# ─────────────────────────────────────────────────────────────
# Diagnostic Settings
# ─────────────────────────────────────────────────────────────
resource "azurerm_monitor_diagnostic_setting" "function_app" {
  count = var.enable_monitoring ? 1 : 0

  name                       = "diag-${var.function_app_name}"
  target_resource_id         = azurerm_linux_function_app.main.id
  log_analytics_workspace_id = var.log_analytics_workspace_id

  enabled_log {
    category = "FunctionAppLogs"
  }

  depends_on = [azurerm_linux_function_app.main]
}
