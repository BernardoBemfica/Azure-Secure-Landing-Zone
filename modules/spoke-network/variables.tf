variable "name_prefix" {
  description = "Prefix used in resource names."
  type        = string
}

variable "spoke_name" {
  description = "Short name of the spoke, e.g. \"app1\"."
  type        = string
}

variable "location" {
  description = "Azure region."
  type        = string
}

variable "resource_group_name" {
  description = "Resource group for spoke resources."
  type        = string
}

variable "address_space" {
  description = "Spoke VNet CIDR. Split into four equal subnets; the first two are used."
  type        = string
}

variable "hub_vnet_id" {
  description = "Hub VNet resource ID."
  type        = string
}

variable "hub_vnet_name" {
  description = "Hub VNet name."
  type        = string
}

variable "hub_resource_group_name" {
  description = "Resource group of the hub VNet."
  type        = string
}

variable "firewall_private_ip" {
  description = "Hub firewall private IP for routing and DNS. Null skips the route table (firewall not deployed)."
  type        = string
  default     = null
}

variable "private_dns_zone_ids" {
  description = "Map of private DNS zone name to ID to link to this spoke."
  type        = map(string)
  default     = {}
}

variable "tags" {
  description = "Tags applied to every resource."
  type        = map(string)
}
