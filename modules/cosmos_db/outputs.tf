# ─────────────────────────────────────────────────────────────
# Cosmos DB Module - Outputs
# ─────────────────────────────────────────────────────────────

output "account_id" {
  description = "Cosmos DB account resource ID"
  value       = azurerm_cosmosdb_account.main.id
}

output "account_name" {
  description = "Cosmos DB account name"
  value       = azurerm_cosmosdb_account.main.name
}

output "endpoint" {
  description = "Cosmos DB endpoint URI"
  value       = azurerm_cosmosdb_account.main.endpoint
  sensitive   = true
}

output "primary_sql_connection_string" {
  description = "Primary SQL connection string"
  value       = try(azurerm_cosmosdb_account.main.primary_sql_connection_string, null)
  sensitive   = true
}

output "connection_string" {
  description = "Cosmos DB connection string"
  value       = try(azurerm_cosmosdb_account.main.primary_sql_connection_string, null)
  sensitive   = true
}

output "database_name" {
  description = "Database name"
  value       = azurerm_cosmosdb_sql_database.database.name
}

output "container_name" {
  description = "Container name"
  value       = azurerm_cosmosdb_sql_container.container.name
}

output "database_id" {
  description = "Database resource ID"
  value       = azurerm_cosmosdb_sql_database.database.id
}

output "container_id" {
  description = "Container resource ID"
  value       = azurerm_cosmosdb_sql_container.container.id
}

output "private_endpoint_id" {
  description = "Private endpoint ID"
  value       = try(azurerm_private_endpoint.cosmos_db[0].id, null)
}

output "cosmos_endpoint_for_function_app" {
  description = "Cosmos DB endpoint for Function App"
  value       = azurerm_cosmosdb_account.main.endpoint
}
