variable "subscription_id" {
  description = "Target subscription GUID."
  type        = string
}

variable "project" {
  description = "Short project code used in names (lowercase, max 6 characters)."
  type        = string
  default     = "lz"

  validation {
    condition     = can(regex("^[a-z0-9]{2,6}$", var.project))
    error_message = "project must be 2-6 lowercase letters or digits."
  }
}

variable "environment" {
  description = "Environment name."
  type        = string
  default     = "dev"
}

variable "location" {
  description = "Primary Azure region."
  type        = string
  default     = "brazilsouth"
}

variable "location_short" {
  description = "Short region code used in names."
  type        = string
  default     = "brs"
}

variable "allowed_locations" {
  description = "Regions permitted by the Allowed locations policy."
  type        = list(string)
  default     = ["brazilsouth"]
}

variable "owner" {
  description = "Owner tag value (team or person accountable for the resources)."
  type        = string

  validation {
    condition     = length(trimspace(var.owner)) > 0
    error_message = "owner must not be empty: every resource carries an owner tag."
  }
}

variable "tags" {
  description = "Extra tags merged into the defaults."
  type        = map(string)
  default     = {}
}

variable "hub_address_space" {
  description = "Hub VNet CIDR."
  type        = string
  default     = "10.0.0.0/22"
}

variable "spokes" {
  description = "Workload spokes keyed by short name."
  type = map(object({
    address_space = string
  }))
  default = {
    app1 = { address_space = "10.1.0.0/22" }
  }
}

variable "deploy_firewall" {
  description = "Deploy Azure Firewall (main cost driver of this landing zone)."
  type        = bool
  default     = true
}

variable "firewall_sku_tier" {
  description = "Azure Firewall tier: Standard or Premium."
  type        = string
  default     = "Standard"
}

variable "allowed_egress_fqdns" {
  description = "FQDNs that spokes may reach over HTTPS through the firewall."
  type        = list(string)
  default = [
    "management.azure.com",
    "login.microsoftonline.com",
  ]
}

variable "log_retention_days" {
  description = "Log Analytics retention in days."
  type        = number
  default     = 90
}

variable "defender_plans" {
  description = "Defender for Cloud plans to enable."
  type        = list(string)
  default     = ["CloudPosture", "KeyVaults", "Arm"]
}

variable "security_contact_email" {
  description = "Mailbox for Defender for Cloud alerts."
  type        = string
}

variable "platform_admins_group_object_id" {
  description = "Entra ID group made PIM-eligible for Contributor. Null to skip."
  type        = string
  default     = null
}

variable "key_vault_admins_group_object_id" {
  description = "Entra ID group granted Key Vault Administrator on workload vaults. Null to skip."
  type        = string
  default     = null
}
