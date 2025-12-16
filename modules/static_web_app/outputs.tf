# ─────────────────────────────────────────────────────────────
# Static Web App Module - Outputs
# ─────────────────────────────────────────────────────────────

output "static_web_app_id" {
  description = "Static Web App resource ID"
  value       = azurerm_static_web_app.main.id
}

output "static_web_app_name" {
  description = "Static Web App name"
  value       = azurerm_static_web_app.main.name
}

output "static_web_app_default_hostname" {
  description = "Static Web App default hostname"
  value       = azurerm_static_web_app.main.default_host_name
}

output "static_web_app_url" {
  description = "Static Web App HTTPS URL"
  value       = "https://${azurerm_static_web_app.main.default_host_name}"
}

output "api_endpoint" {
  description = "Function App API endpoint"
  value       = var.function_app_url
}

output "application_insights_key" {
  description = "Application Insights instrumentation key"
  value       = try(azurerm_application_insights.swa[0].instrumentation_key, null)
  sensitive   = true
}

output "swa_config" {
  description = "SPA configuration"
  value       = local.swa_config
}
