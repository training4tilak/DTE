# ─────────────────────────────────────────────────────────────
# Function App Module - Outputs
# ─────────────────────────────────────────────────────────────

output "function_app_id" {
  description = "Function App resource ID"
  value       = azurerm_linux_function_app.main.id
}

output "function_app_name" {
  description = "Function App name"
  value       = azurerm_linux_function_app.main.name
}

output "function_app_default_hostname" {
  description = "Function App default hostname"
  value       = azurerm_linux_function_app.main.default_hostname
}

output "function_app_url" {
  description = "Function App URL"
  value       = "https://${azurerm_linux_function_app.main.default_hostname}"
}

output "identity_principal_id" {
  description = "Managed Identity principal ID"
  value       = azurerm_linux_function_app.main.identity[0].principal_id
}

output "identity_tenant_id" {
  description = "Managed Identity tenant ID"
  value       = azurerm_linux_function_app.main.identity[0].tenant_id
}

output "storage_account_id" {
  description = "Storage account resource ID"
  value       = azurerm_storage_account.function_app.id
}

output "application_insights_instrumentation_key" {
  description = "Application Insights instrumentation key"
  value       = try(azurerm_application_insights.main[0].instrumentation_key, null)
  sensitive   = true
}

output "private_endpoint_id" {
  description = "Private endpoint ID"
  value       = try(azurerm_private_endpoint.function_app[0].id, null)
}
