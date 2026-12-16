output "vnet_id" {
  description = "Hub VNet resource ID."
  value       = azurerm_virtual_network.hub.id
}

output "vnet_name" {
  description = "Hub VNet name."
  value       = azurerm_virtual_network.hub.name
}

output "firewall_private_ip" {
  description = "Private IP of Azure Firewall, used as next hop and DNS server by spokes. Null when the firewall is not deployed."
  value       = var.deploy_firewall ? azurerm_firewall.hub[0].ip_configuration[0].private_ip_address : null
}

output "private_dns_zone_ids" {
  description = "Map of private DNS zone name to resource ID."
  value       = { for name, zone in azurerm_private_dns_zone.this : name => zone.id }
}
