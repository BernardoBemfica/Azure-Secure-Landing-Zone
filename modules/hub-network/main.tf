# Hub virtual network: the only place with an internet-facing IP (the
# firewall). All spoke egress is forced through it by user-defined routes.

resource "azurerm_virtual_network" "hub" {
  name                = "vnet-${var.name_prefix}-hub"
  location            = var.location
  resource_group_name = var.resource_group_name
  address_space       = [var.address_space]
  tags                = var.tags
}

# Azure requires this exact subnet name for Azure Firewall; NSGs are not
# supported on it, which is why the custom Checkov policy excludes it.
resource "azurerm_subnet" "firewall" {
  name                 = "AzureFirewallSubnet"
  resource_group_name  = var.resource_group_name
  virtual_network_name = azurerm_virtual_network.hub.name
  address_prefixes     = [cidrsubnet(var.address_space, 2, 0)]
}

resource "azurerm_public_ip" "firewall" {
  count = var.deploy_firewall ? 1 : 0

  name                = "pip-${var.name_prefix}-afw"
  location            = var.location
  resource_group_name = var.resource_group_name
  allocation_method   = "Static"
  sku                 = "Standard"
  zones               = var.availability_zones
  tags                = var.tags
}

resource "azurerm_firewall_policy" "hub" {
  #checkov:skip=CKV_AZURE_220:IDPS needs the Premium tier; it is set to Deny automatically when firewall_sku_tier = "Premium".
  count = var.deploy_firewall ? 1 : 0

  name                     = "afwp-${var.name_prefix}"
  location                 = var.location
  resource_group_name      = var.resource_group_name
  sku                      = var.firewall_sku_tier
  threat_intelligence_mode = "Deny"

  # The firewall answers DNS for the spokes, so private DNS zones linked to
  # the hub resolve everywhere and FQDN rules see the queries.
  dns {
    proxy_enabled = true
  }

  # Premium only: block traffic that matches known attack signatures.
  dynamic "intrusion_detection" {
    for_each = var.firewall_sku_tier == "Premium" ? [1] : []
    content {
      mode = "Deny"
    }
  }

  tags = var.tags
}

# Default deny: only what is listed here leaves the network.
resource "azurerm_firewall_policy_rule_collection_group" "egress" {
  count = var.deploy_firewall ? 1 : 0

  name               = "rcg-egress"
  firewall_policy_id = azurerm_firewall_policy.hub[0].id
  priority           = 200

  application_rule_collection {
    name     = "allow-approved-https"
    priority = 200
    action   = "Allow"

    rule {
      name              = "approved-fqdns"
      source_addresses  = var.spoke_address_spaces
      destination_fqdns = var.allowed_egress_fqdns

      protocols {
        type = "Https"
        port = 443
      }
    }
  }
}

resource "azurerm_firewall" "hub" {
  #checkov:skip=CKV_AZURE_216:Threat intelligence is enforced as Deny in the attached Firewall Policy (threat_intelligence_mode).
  count = var.deploy_firewall ? 1 : 0

  name                = "afw-${var.name_prefix}"
  location            = var.location
  resource_group_name = var.resource_group_name
  sku_name            = "AZFW_VNet"
  sku_tier            = var.firewall_sku_tier
  firewall_policy_id  = azurerm_firewall_policy.hub[0].id
  zones               = var.availability_zones

  ip_configuration {
    name                 = "ipconfig"
    subnet_id            = azurerm_subnet.firewall.id
    public_ip_address_id = azurerm_public_ip.firewall[0].id
  }

  tags = var.tags

  depends_on = [azurerm_firewall_policy_rule_collection_group.egress]
}

resource "azurerm_monitor_diagnostic_setting" "firewall" {
  count = var.deploy_firewall ? 1 : 0

  name                           = "diag-to-law"
  target_resource_id             = azurerm_firewall.hub[0].id
  log_analytics_workspace_id     = var.log_analytics_workspace_id
  log_analytics_destination_type = "Dedicated"

  enabled_log {
    category_group = "allLogs"
  }

  enabled_metric {
    category = "AllMetrics"
  }
}

# Private DNS zones for Private Endpoints live in the hub and are linked to
# every spoke, so PaaS names resolve to private IPs only.
resource "azurerm_private_dns_zone" "this" {
  for_each = toset(var.private_dns_zones)

  name                = each.value
  resource_group_name = var.resource_group_name
  tags                = var.tags
}

resource "azurerm_private_dns_zone_virtual_network_link" "hub" {
  for_each = azurerm_private_dns_zone.this

  name                 = "link-${azurerm_virtual_network.hub.name}"
  private_dns_zone_id  = each.value.id
  virtual_network_id   = azurerm_virtual_network.hub.id
  registration_enabled = false
  tags                 = var.tags
}
