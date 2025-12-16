# ─────────────────────────────────────────────────────────────
# Key Vault Module - Main Configuration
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
# Key Vault Resource
# ─────────────────────────────────────────────────────────────
resource "azurerm_key_vault" "main" {
  name                = var.key_vault_name
  location            = data.azurerm_resource_group.rg.location
  resource_group_name = data.azurerm_resource_group.rg.name
  tenant_id           = var.tenant_id
  sku_name            = var.sku_name

  soft_delete_retention_days = var.enable_soft_delete ? var.soft_delete_retention_days : null
  purge_protection_enabled   = var.enable_purge_protection
  public_network_access_enabled = !var.enable_private_endpoint

  tags = var.tags

  depends_on = [data.azurerm_resource_group.rg]
}

# ─────────────────────────────────────────────────────────────
# Private Endpoint
# ─────────────────────────────────────────────────────────────
resource "azurerm_private_endpoint" "key_vault" {
  count = var.enable_private_endpoint ? 1 : 0

  name                = "pe-kv-${var.project_name}-${var.environment}"
  location            = data.azurerm_resource_group.rg.location
  resource_group_name = data.azurerm_resource_group.rg.name
  subnet_id           = var.private_endpoint_subnet_id

  private_service_connection {
    name                           = "psc-kv-${var.project_name}-${var.environment}"
    private_connection_resource_id = azurerm_key_vault.main.id
    subresource_names              = ["vault"]
    is_manual_connection           = false
  }

  tags = var.tags

  depends_on = [azurerm_key_vault.main]
}

# ─────────────────────────────────────────────────────────────
# RBAC Role Assignment - Grant Managed Identities Access
# ─────────────────────────────────────────────────────────────
resource "azurerm_role_assignment" "managed_identity_access" {
  for_each = toset(var.managed_identities_access)

  scope              = azurerm_key_vault.main.id
  role_definition_name = "Key Vault Secrets User"
  principal_id       = each.value

  depends_on = [azurerm_key_vault.main]
}


# ─────────────────────────────────────────────────────────────
# Key Vault Secrets
# ─────────────────────────────────────────────────────────────
resource "azurerm_key_vault_secret" "secrets" {
  for_each = nonsensitive(var.secrets)

  name         = each.key
  value        = each.value
  key_vault_id = azurerm_key_vault.main.id

  depends_on = [azurerm_key_vault.main]
}

# ─────────────────────────────────────────────────────────────
# Diagnostic Settings
# ─────────────────────────────────────────────────────────────
resource "azurerm_monitor_diagnostic_setting" "key_vault" {
  count = var.enable_monitoring ? 1 : 0

  name                       = "diag-${var.key_vault_name}"
  target_resource_id         = azurerm_key_vault.main.id
  log_analytics_workspace_id = var.log_analytics_workspace_id

  enabled_log {
    category = "AuditEvent"
  }

  enabled_metric {
    category = "AllMetrics"
  }

  depends_on = [azurerm_key_vault.main]
}
