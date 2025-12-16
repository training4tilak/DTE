# ─────────────────────────────────────────────────────────────
# Static Web App Module - Main Configuration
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

# ─────────────────────────────────────────────────────────────
# Static Web App
# ─────────────────────────────────────────────────────────────
resource "azurerm_static_web_app" "main" {
  name                = var.static_web_app_name
  location            = "eastus"  # SWA location is always eastus
  resource_group_name = data.azurerm_resource_group.rg.name
  sku_size            = var.sku
  sku_tier            = var.sku

  tags = var.tags

  depends_on = [data.azurerm_resource_group.rg]
}

# ─────────────────────────────────────────────────────────────
# Application Insights for SPA
# ─────────────────────────────────────────────────────────────
resource "azurerm_application_insights" "swa" {
  count = var.enable_monitoring ? 1 : 0

  name                = "appi-swa-${var.project_name}-${var.environment}"
  location            = data.azurerm_resource_group.rg.location
  resource_group_name = data.azurerm_resource_group.rg.name
  application_type    = "web"
  workspace_id        = var.log_analytics_workspace_id

  retention_in_days = 30

  tags = var.tags

  depends_on = [data.azurerm_resource_group.rg]
}

locals {
  swa_config = {
    apiEndpoint = var.function_app_url
    environment = var.environment
    appInsights = var.enable_monitoring ? try(azurerm_application_insights.swa[0].instrumentation_key, "") : ""
  }
}
