output "policy_assignment_ids" {
  description = "IDs of the subscription-level policy assignments."
  value = {
    mcsb_v2           = azurerm_subscription_policy_assignment.mcsb.id
    allowed_locations = azurerm_subscription_policy_assignment.allowed_locations.id
    require_owner_tag = azurerm_subscription_policy_assignment.require_owner_tag.id
  }
}

output "defender_plans_enabled" {
  description = "Defender for Cloud plans on the Standard tier."
  value       = sort(keys(azurerm_security_center_subscription_pricing.plans))
}
