# ─────────────────────────────────────────────────────────────
# Root Module - Outputs
# Pass to consumers/dashboards
# ─────────────────────────────────────────────────────────────

output "resource_group_name" {
  description = "Resource group name"
  value       = azurerm_resource_group.main.name
}

output "resource_group_id" {
  description = "Resource group ID"
  value       = azurerm_resource_group.main.id
}

output "function_app_url" {
  description = "Function App API endpoint URL"
  value       = module.function_app.function_app_url
}

output "function_app_name" {
  description = "Function App name"
  value       = module.function_app.function_app_name
}

output "static_web_app_url" {
  description = "Static Web App URL"
  value       = module.static_web_app.static_web_app_url
}

output "static_web_app_name" {
  description = "Static Web App name"
  value       = module.static_web_app.static_web_app_name
}

output "cosmos_db_endpoint" {
  description = "Cosmos DB endpoint"
  value       = module.cosmos_db.endpoint
  sensitive   = true
}

output "key_vault_id" {
  description = "Key Vault ID"
  value       = module.key_vault.key_vault_id
}

output "key_vault_name" {
  description = "Key Vault name"
  value       = module.key_vault.key_vault_name
}

output "vnet_id" {
  description = "Virtual Network ID"
  value       = module.networking.vnet_id
}

output "log_analytics_workspace_id" {
  description = "Log Analytics Workspace ID"
  value       = try(module.monitoring[0].log_analytics_workspace_id, null)
}

output "application_insights_id" {
  description = "Application Insights ID"
  value       = try(module.monitoring[0].application_insights_id, null)
}
