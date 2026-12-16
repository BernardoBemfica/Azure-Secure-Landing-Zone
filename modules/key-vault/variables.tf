variable "name_prefix" {
  description = "Prefix used in resource names. Keep it short: Key Vault names are limited to 24 characters."
  type        = string
}

variable "location" {
  description = "Azure region."
  type        = string
}

variable "resource_group_name" {
  description = "Resource group for the vault and its Private Endpoint."
  type        = string
}

variable "private_endpoint_subnet_id" {
  description = "Subnet that hosts the vault's Private Endpoint."
  type        = string
}

variable "private_dns_zone_id" {
  description = "ID of the privatelink.vaultcore.azure.net private DNS zone."
  type        = string
}

variable "log_analytics_workspace_id" {
  description = "Workspace that receives vault audit logs."
  type        = string
}

variable "admin_group_object_id" {
  description = "Entra ID group granted Key Vault Administrator. Null to skip."
  type        = string
  default     = null
}

variable "tags" {
  description = "Tags applied to every resource."
  type        = map(string)
}
