output "log_analytics_workspace_id" {
  description = "Central Log Analytics workspace."
  value       = module.monitoring.workspace_id
}

output "hub_vnet_id" {
  description = "Hub VNet ID."
  value       = module.hub.vnet_id
}

output "firewall_private_ip" {
  description = "Azure Firewall private IP (null when not deployed)."
  value       = module.hub.firewall_private_ip
}

output "key_vault_uris" {
  description = "Workload Key Vault URIs, by spoke."
  value       = { for k, kv in module.key_vault : k => kv.key_vault_uri }
}

output "policy_assignment_ids" {
  description = "Subscription policy assignments."
  value       = module.governance.policy_assignment_ids
}
