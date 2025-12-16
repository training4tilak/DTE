# ─────────────────────────────────────────────────────────────
# Key Vault Module - Outputs
# ─────────────────────────────────────────────────────────────

output "key_vault_id" {
  description = "Key Vault resource ID"
  value       = azurerm_key_vault.main.id
}

output "key_vault_name" {
  description = "Key Vault name"
  value       = azurerm_key_vault.main.name
}

output "key_vault_uri" {
  description = "Key Vault URI"
  value       = azurerm_key_vault.main.vault_uri
}

output "private_endpoint_id" {
  description = "Private endpoint ID"
  value       = try(azurerm_private_endpoint.key_vault[0].id, null)
}

output "secrets" {
  description = "Map of secret IDs"
  value = {
    for key, secret in azurerm_key_vault_secret.secrets : key => {
      id = secret.versionless_id
    }
  }
  sensitive = true
}
