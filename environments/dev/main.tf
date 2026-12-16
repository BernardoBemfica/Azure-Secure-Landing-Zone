locals {
  name_prefix     = "${var.project}-${var.environment}-${var.location_short}"
  subscription_id = "/subscriptions/${var.subscription_id}"

  # CI passes unset optional values as empty strings; treat them as null.
  platform_admins_group_object_id  = try(coalesce(var.platform_admins_group_object_id), null)
  key_vault_admins_group_object_id = try(coalesce(var.key_vault_admins_group_object_id), null)

  tags = merge(var.tags, {
    environment = var.environment
    owner       = var.owner
    managed-by  = "terraform"
    repository  = "azure-secure-landing-zone"
  })
}

resource "azurerm_resource_group" "platform" {
  name     = "rg-${local.name_prefix}-platform"
  location = var.location
  tags     = local.tags
}

resource "azurerm_resource_group" "spoke" {
  for_each = var.spokes

  name     = "rg-${local.name_prefix}-${each.key}"
  location = var.location
  tags     = local.tags
}

module "monitoring" {
  source = "../../modules/monitoring"

  name_prefix         = local.name_prefix
  location            = var.location
  resource_group_name = azurerm_resource_group.platform.name
  subscription_id     = local.subscription_id
  retention_in_days   = var.log_retention_days
  tags                = local.tags
}

module "hub" {
  source = "../../modules/hub-network"

  name_prefix                = local.name_prefix
  location                   = var.location
  resource_group_name        = azurerm_resource_group.platform.name
  address_space              = var.hub_address_space
  spoke_address_spaces       = [for s in values(var.spokes) : s.address_space]
  deploy_firewall            = var.deploy_firewall
  firewall_sku_tier          = var.firewall_sku_tier
  allowed_egress_fqdns       = var.allowed_egress_fqdns
  log_analytics_workspace_id = module.monitoring.workspace_id
  tags                       = local.tags
}

module "spoke" {
  source   = "../../modules/spoke-network"
  for_each = var.spokes

  name_prefix             = local.name_prefix
  spoke_name              = each.key
  location                = var.location
  resource_group_name     = azurerm_resource_group.spoke[each.key].name
  address_space           = each.value.address_space
  hub_vnet_id             = module.hub.vnet_id
  hub_vnet_name           = module.hub.vnet_name
  hub_resource_group_name = azurerm_resource_group.platform.name
  firewall_private_ip     = module.hub.firewall_private_ip
  private_dns_zone_ids    = module.hub.private_dns_zone_ids
  tags                    = local.tags
}

module "key_vault" {
  source   = "../../modules/key-vault"
  for_each = var.spokes

  name_prefix                = "${var.project}-${each.key}"
  location                   = var.location
  resource_group_name        = azurerm_resource_group.spoke[each.key].name
  private_endpoint_subnet_id = module.spoke[each.key].private_endpoint_subnet_id
  private_dns_zone_id        = module.hub.private_dns_zone_ids["privatelink.vaultcore.azure.net"]
  log_analytics_workspace_id = module.monitoring.workspace_id
  admin_group_object_id      = local.key_vault_admins_group_object_id
  tags                       = local.tags
}

module "governance" {
  source = "../../modules/governance"

  subscription_id                 = local.subscription_id
  allowed_locations               = var.allowed_locations
  spoke_resource_group_ids        = { for k, rg in azurerm_resource_group.spoke : k => rg.id }
  defender_plans                  = var.defender_plans
  security_contact_email          = var.security_contact_email
  platform_admins_group_object_id = local.platform_admins_group_object_id
}
