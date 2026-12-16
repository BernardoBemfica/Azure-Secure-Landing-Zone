output "key_vault_id" {
  description = "Key Vault resource ID."
  value       = azurerm_key_vault.this.id
}

output "key_vault_uri" {
  description = "Key Vault URI (resolves to the Private Endpoint inside the network)."
  value       = azurerm_key_vault.this.vault_uri
}

output "workload_identity_client_id" {
  description = "Client ID of the workload's user-assigned managed identity."
  value       = azurerm_user_assigned_identity.workload.client_id
}
