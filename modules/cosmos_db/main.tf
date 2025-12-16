# ─────────────────────────────────────────────────────────────
# Cosmos DB Module - Main Configuration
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
# Cosmos DB Account
# ─────────────────────────────────────────────────────────────
resource "azurerm_cosmosdb_account" "main" {
  name                = var.cosmos_account_name
  location            = data.azurerm_resource_group.rg.location
  resource_group_name = data.azurerm_resource_group.rg.name
  offer_type          = "Standard"

  consistency_policy {
    consistency_level = var.consistency_level
  }

  geo_location {
    location          = data.azurerm_resource_group.rg.location
    failover_priority = 0
    zone_redundant    = true
  }

  automatic_failover_enabled = var.enable_automatic_failover
  public_network_access_enabled = var.enable_public_network_access
  is_virtual_network_filter_enabled = true

  backup {
    type                = "Periodic"
    interval_in_minutes = 240
    retention_in_hours  = var.backup_retention_days * 24
    storage_redundancy  = "Geo"
  }

  tags = var.tags

  depends_on = [data.azurerm_resource_group.rg]
}

# ─────────────────────────────────────────────────────────────
# Cosmos DB Database
# ─────────────────────────────────────────────────────────────
resource "azurerm_cosmosdb_sql_database" "database" {
  name                = var.database_name
  resource_group_name = data.azurerm_resource_group.rg.name
  account_name        = azurerm_cosmosdb_account.main.name

  autoscale_settings {
    max_throughput = var.enable_autoscale ? var.autoscale_max_throughput : null
  }

  throughput = !var.enable_autoscale ? var.throughput : null

  depends_on = [azurerm_cosmosdb_account.main]
}

# ─────────────────────────────────────────────────────────────
# Cosmos DB Container
# ─────────────────────────────────────────────────────────────
resource "azurerm_cosmosdb_sql_container" "container" {
  name                = var.container_name
  resource_group_name = data.azurerm_resource_group.rg.name
  account_name        = azurerm_cosmosdb_account.main.name
  database_name       = azurerm_cosmosdb_sql_database.database.name
  partition_key_paths = [var.partition_key_path]

  indexing_policy {
    indexing_mode = "consistent"

    included_path {
      path = "/*"
    }

    excluded_path {
      path = "/\"_etag\"/?"
    }
  }

  unique_key {
    paths = ["/email", "/departmentId"]
  }

  depends_on = [azurerm_cosmosdb_sql_database.database]
}

# ─────────────────────────────────────────────────────────────
# Private Endpoint
# ─────────────────────────────────────────────────────────────
resource "azurerm_private_endpoint" "cosmos_db" {
  count = var.enable_private_endpoint ? 1 : 0

  name                = "pe-cosmos-${var.project_name}-${var.environment}"
  location            = data.azurerm_resource_group.rg.location
  resource_group_name = data.azurerm_resource_group.rg.name
  subnet_id           = var.private_endpoint_subnet_id

  private_service_connection {
    name                           = "psc-cosmos-${var.project_name}-${var.environment}"
    private_connection_resource_id = azurerm_cosmosdb_account.main.id
    subresource_names              = ["Sql"]
    is_manual_connection           = false
  }

  tags = var.tags

  depends_on = [azurerm_cosmosdb_account.main]
}

# ─────────────────────────────────────────────────────────────
# RBAC Role Assignment
# ─────────────────────────────────────────────────────────────
resource "azurerm_role_assignment" "cosmosdb_data_contributor" {
  for_each = toset(var.managed_identities_access)

  scope              = azurerm_cosmosdb_account.main.id
  role_definition_name = "Cosmos DB Built-in Data Contributor"
  principal_id       = each.value

  depends_on = [azurerm_cosmosdb_account.main]
}

# ─────────────────────────────────────────────────────────────
# Diagnostic Settings
# ─────────────────────────────────────────────────────────────
resource "azurerm_monitor_diagnostic_setting" "cosmos_db" {
  count = var.enable_monitoring ? 1 : 0

  name                       = "diag-${var.cosmos_account_name}"
  target_resource_id         = azurerm_cosmosdb_account.main.id
  log_analytics_workspace_id = var.log_analytics_workspace_id

  enabled_log {
    category = "DataPlaneRequests"
  }

  enabled_log {
    category = "QueryRuntimeStatistics"
  }

  depends_on = [azurerm_cosmosdb_account.main]
}
