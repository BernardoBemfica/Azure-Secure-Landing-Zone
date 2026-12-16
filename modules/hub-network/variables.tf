variable "name_prefix" {
  description = "Prefix used in resource names."
  type        = string
}

variable "location" {
  description = "Azure region."
  type        = string
}

variable "resource_group_name" {
  description = "Resource group for hub resources."
  type        = string
}

variable "address_space" {
  description = "Hub VNet CIDR. The first /x+2 block becomes AzureFirewallSubnet (must be at least /26)."
  type        = string
  default     = "10.0.0.0/22"
}

variable "spoke_address_spaces" {
  description = "CIDRs of all spokes; used as sources in firewall rules."
  type        = list(string)
}

variable "deploy_firewall" {
  description = "Deploy Azure Firewall. Disable to plan or test the rest of the landing zone without firewall cost."
  type        = bool
  default     = true
}

variable "firewall_sku_tier" {
  description = "Azure Firewall tier: Standard or Premium (Premium adds IDPS and TLS inspection)."
  type        = string
  default     = "Standard"

  validation {
    condition     = contains(["Standard", "Premium"], var.firewall_sku_tier)
    error_message = "firewall_sku_tier must be Standard or Premium."
  }
}

variable "availability_zones" {
  description = "Availability zones for the firewall and its public IP."
  type        = list(string)
  default     = ["1", "2", "3"]
}

variable "allowed_egress_fqdns" {
  description = "FQDNs spokes may reach over HTTPS. Everything else is denied."
  type        = list(string)
}

variable "private_dns_zones" {
  description = "Private DNS zones to create for Private Endpoints."
  type        = list(string)
  default     = ["privatelink.vaultcore.azure.net"]
}

variable "log_analytics_workspace_id" {
  description = "Workspace that receives firewall logs."
  type        = string
}

variable "tags" {
  description = "Tags applied to every resource."
  type        = map(string)
}
