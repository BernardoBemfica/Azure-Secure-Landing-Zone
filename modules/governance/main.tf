# Subscription guardrails: Defender for Cloud plans, Azure Policy, and
# just-in-time (PIM) access for platform administrators.

locals {
  # Built-in definition IDs, verified against github.com/Azure/azure-policy.
  policy = {
    mcsb_v2               = "/providers/Microsoft.Authorization/policySetDefinitions/e3ec7e09-768c-4b64-882c-fcada3772047"
    allowed_locations     = "/providers/Microsoft.Authorization/policyDefinitions/e56962a6-4747-49cd-b67b-bf8b01975c4c"
    require_rg_tag        = "/providers/Microsoft.Authorization/policyDefinitions/96670d01-0a4d-4649-9c89-2d3abc0a5025"
    not_allowed_resources = "/providers/Microsoft.Authorization/policyDefinitions/6c112d4e-5bc7-47ae-a041-ea2d9dccd749"
  }
}

# --- Microsoft Defender for Cloud -------------------------------------------

resource "azurerm_security_center_subscription_pricing" "plans" {
  for_each = toset(var.defender_plans)

  tier          = "Standard"
  resource_type = each.value
}

resource "azurerm_security_center_contact" "this" {
  #checkov:skip=CKV_AZURE_20:Alerts go to a monitored team mailbox; a personal phone number is not published in code.
  name                = "default"
  email               = var.security_contact_email
  alert_notifications = true
  alerts_to_admins    = true
}

# --- Azure Policy -------------------------------------------------------------

# Microsoft cloud security benchmark v2: continuous posture assessment that
# feeds Defender for Cloud recommendations and Secure Score.
resource "azurerm_subscription_policy_assignment" "mcsb" {
  name                 = "mcsb-v2"
  display_name         = "Microsoft cloud security benchmark v2"
  subscription_id      = var.subscription_id
  policy_definition_id = local.policy.mcsb_v2
}

# Data residency (LGPD/GDPR): resources may only be created in approved regions.
resource "azurerm_subscription_policy_assignment" "allowed_locations" {
  name                 = "allowed-locations"
  display_name         = "Allowed locations"
  subscription_id      = var.subscription_id
  policy_definition_id = local.policy.allowed_locations

  parameters = jsonencode({
    listOfAllowedLocations = { value = var.allowed_locations }
  })

  non_compliance_message {
    content = "Resources must be deployed to an approved region: ${join(", ", var.allowed_locations)}."
  }
}

# Ownership: every resource group must name an owner.
resource "azurerm_subscription_policy_assignment" "require_owner_tag" {
  name                 = "require-rg-owner-tag"
  display_name         = "Require an owner tag on resource groups"
  subscription_id      = var.subscription_id
  policy_definition_id = local.policy.require_rg_tag

  parameters = jsonencode({
    tagName = { value = "owner" }
  })

  non_compliance_message {
    content = "Resource groups must have an 'owner' tag."
  }
}

# Spokes never get public IPs: internet exposure only through the hub.
resource "azurerm_resource_group_policy_assignment" "deny_public_ip" {
  for_each = var.spoke_resource_group_ids

  name                 = "deny-public-ip"
  display_name         = "Deny public IP addresses in spoke"
  resource_group_id    = each.value
  policy_definition_id = local.policy.not_allowed_resources

  parameters = jsonencode({
    listOfResourceTypesNotAllowed = { value = ["Microsoft.Network/publicIPAddresses"] }
  })

  non_compliance_message {
    content = "Public IPs are not allowed in spokes. Publish through the hub."
  }
}

# --- Privileged Identity Management ------------------------------------------

# Platform admins hold no standing Contributor access: they are eligible and
# activate it just in time, with justification, through PIM.
data "azurerm_role_definition" "contributor" {
  name = "Contributor"
}

resource "time_static" "pim_start" {}

resource "azurerm_pim_eligible_role_assignment" "platform_admins" {
  count = var.platform_admins_group_object_id == null ? 0 : 1

  scope              = var.subscription_id
  role_definition_id = "${var.subscription_id}${data.azurerm_role_definition.contributor.id}"
  principal_id       = var.platform_admins_group_object_id
  justification      = "Platform team: just-in-time Contributor, managed as code."

  schedule {
    start_date_time = time_static.pim_start.rfc3339
    expiration {
      duration_days = var.pim_eligibility_days
    }
  }
}
