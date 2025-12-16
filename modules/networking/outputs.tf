# ─────────────────────────────────────────────────────────────
# Networking Module - Outputs
# Expose VNet, subnet, and NSG resources for other modules
# ─────────────────────────────────────────────────────────────

output "vnet_id" {
  description = "VNet resource ID"
  value       = azurerm_virtual_network.main.id
}

output "vnet_name" {
  description = "VNet name"
  value       = azurerm_virtual_network.main.name
}

output "subnets" {
  description = "Map of subnets with their IDs and details"
  value = {
    for key, subnet in azurerm_subnet.subnets : key => {
      id                = subnet.id
      name              = subnet.name
      address_prefixes  = subnet.address_prefixes
      service_endpoints = subnet.service_endpoints
    }
  }
}

output "nsgs" {
  description = "Map of NSGs"
  value = {
    for key, nsg in azurerm_network_security_group.nsgs : key => {
      id   = nsg.id
      name = nsg.name
    }
  }
}
