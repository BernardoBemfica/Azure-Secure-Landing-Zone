variable "subscription_id" {
  description = "Full subscription resource ID (/subscriptions/<guid>)."
  type        = string
}

variable "allowed_locations" {
  description = "Regions where resources may be created."
  type        = list(string)
}

variable "spoke_resource_group_ids" {
  description = "Map of spoke name to resource group ID; public IPs are denied in each."
  type        = map(string)
}

variable "defender_plans" {
  description = "Defender for Cloud plans to enable on the Standard tier."
  type        = list(string)
  default     = ["CloudPosture", "KeyVaults", "Arm"]
}

variable "security_contact_email" {
  description = "Mailbox that receives Defender for Cloud alerts."
  type        = string
}

variable "platform_admins_group_object_id" {
  description = "Entra ID group made PIM-eligible for Contributor on the subscription. Null to skip."
  type        = string
  default     = null
}

variable "pim_eligibility_days" {
  description = "How long the PIM eligibility lasts before it must be renewed."
  type        = number
  default     = 180
}
