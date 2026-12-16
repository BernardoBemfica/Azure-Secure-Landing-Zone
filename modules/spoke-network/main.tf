# Workload spoke: no public IPs, no default outbound access, every subnet
# behind an NSG, and all internet-bound traffic routed through the hub firewall.

resource "azurerm_virtual_network" "spoke" {
  name                = "vnet-${var.name_prefix}-${var.spoke_name}"
  location            = var.location
  resource_group_name = var.resource_group_name
  address_space       = [var.address_space]

  # Use the firewall's DNS proxy so private DNS zones linked to the hub resolve.
  dns_servers = var.firewall_private_ip == null ? [] : [var.firewall_private_ip]

  tags = var.tags
}

resource "azurerm_subnet" "workload" {
  name                            = "snet-workload"
  resource_group_name             = var.resource_group_name
  virtual_network_name            = azurerm_virtual_network.spoke.name
  address_prefixes                = [cidrsubnet(var.address_space, 2, 0)]
  default_outbound_access_enabled = false
}

resource "azurerm_subnet" "private_endpoints" {
  name                            = "snet-private-endpoints"
  resource_group_name             = var.resource_group_name
  virtual_network_name            = azurerm_virtual_network.spoke.name
  address_prefixes                = [cidrsubnet(var.address_space, 2, 1)]
  default_outbound_access_enabled = false

  # Let the NSG apply to Private Endpoint traffic too.
  private_endpoint_network_policies = "NetworkSecurityGroupEnabled"
}

locals {
  subnets = {
    workload          = azurerm_subnet.workload
    private_endpoints = azurerm_subnet.private_endpoints
  }
}

resource "azurerm_network_security_group" "this" {
  for_each = local.subnets

  name                = "nsg-${var.name_prefix}-${var.spoke_name}-${replace(each.key, "_", "-")}"
  location            = var.location
  resource_group_name = var.resource_group_name

  # Explicit, logged deny for anything arriving from the internet. Azure's
  # default rules already deny it; stating it makes intent reviewable.
  security_rule {
    name                       = "Deny-Internet-Inbound"
    priority                   = 4000
    direction                  = "Inbound"
    access                     = "Deny"
    protocol                   = "*"
    source_port_range          = "*"
    destination_port_range     = "*"
    source_address_prefix      = "Internet"
    destination_address_prefix = "*"
  }

  tags = var.tags
}

resource "azurerm_subnet_network_security_group_association" "this" {
  for_each = local.subnets

  subnet_id                 = each.value.id
  network_security_group_id = azurerm_network_security_group.this[each.key].id
}

# Force-tunnel internet egress through the hub firewall.
resource "azurerm_route_table" "spoke" {
  count = var.firewall_private_ip == null ? 0 : 1

  name                          = "rt-${var.name_prefix}-${var.spoke_name}"
  location                      = var.location
  resource_group_name           = var.resource_group_name
  bgp_route_propagation_enabled = false

  route {
    name                   = "default-via-firewall"
    address_prefix         = "0.0.0.0/0"
    next_hop_type          = "VirtualAppliance"
    next_hop_in_ip_address = var.firewall_private_ip
  }

  tags = var.tags
}

resource "azurerm_subnet_route_table_association" "workload" {
  count = var.firewall_private_ip == null ? 0 : 1

  subnet_id      = azurerm_subnet.workload.id
  route_table_id = azurerm_route_table.spoke[0].id
}

resource "azurerm_virtual_network_peering" "spoke_to_hub" {
  name                         = "peer-${var.spoke_name}-to-hub"
  resource_group_name          = var.resource_group_name
  virtual_network_name         = azurerm_virtual_network.spoke.name
  remote_virtual_network_id    = var.hub_vnet_id
  allow_virtual_network_access = true
  allow_forwarded_traffic      = true
}

resource "azurerm_virtual_network_peering" "hub_to_spoke" {
  name                         = "peer-hub-to-${var.spoke_name}"
  resource_group_name          = var.hub_resource_group_name
  virtual_network_name         = var.hub_vnet_name
  remote_virtual_network_id    = azurerm_virtual_network.spoke.id
  allow_virtual_network_access = true
  allow_forwarded_traffic      = true
}

resource "azurerm_private_dns_zone_virtual_network_link" "spoke" {
  for_each = var.private_dns_zone_ids

  name                 = "link-${azurerm_virtual_network.spoke.name}"
  private_dns_zone_id  = each.value
  virtual_network_id   = azurerm_virtual_network.spoke.id
  registration_enabled = false
  tags                 = var.tags
}
