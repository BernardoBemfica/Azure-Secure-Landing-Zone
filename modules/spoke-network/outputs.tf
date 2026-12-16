output "vnet_id" {
  description = "Spoke VNet resource ID."
  value       = azurerm_virtual_network.spoke.id
}

output "workload_subnet_id" {
  description = "Subnet for workloads."
  value       = azurerm_subnet.workload.id
}

output "private_endpoint_subnet_id" {
  description = "Subnet for Private Endpoints."
  value       = azurerm_subnet.private_endpoints.id
}
