variable "name_prefix" {
  description = "Prefix used in resource names, e.g. \"lz-dev-brs\"."
  type        = string
}

variable "location" {
  description = "Azure region for the workspace."
  type        = string
}

variable "resource_group_name" {
  description = "Resource group that holds the workspace."
  type        = string
}

variable "subscription_id" {
  description = "Full subscription resource ID (/subscriptions/<guid>) whose Activity Log is exported."
  type        = string
}

variable "retention_in_days" {
  description = "Log retention in days (30-730)."
  type        = number
  default     = 90

  validation {
    condition     = var.retention_in_days >= 30 && var.retention_in_days <= 730
    error_message = "retention_in_days must be between 30 and 730."
  }
}

variable "tags" {
  description = "Tags applied to every resource."
  type        = map(string)
}
