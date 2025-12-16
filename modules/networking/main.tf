# ─────────────────────────────────────────────────────────────
# Networking Module - Main Configuration
# Creates VNet, subnets, NSGs, and network security policies
# ─────────────────────────────────────────────────────────────

terraform {
  required_providers {
    azurerm = {
      source  = "hashicorp/azurerm"
      version = "~> 4.0"
    }
  }
}

# Data source: Get resource group reference
data "azurerm_resource_group" "rg" {
  name = var.resource_group_name
}

# ─────────────────────────────────────────────────────────────
# Virtual Network
# ─────────────────────────────────────────────────────────────
resource "azurerm_virtual_network" "main" {
  name                = "vnet-${var.project_name}-${var.environment}"
  location            = data.azurerm_resource_group.rg.location
  resource_group_name = data.azurerm_resource_group.rg.name
  address_space       = var.vnet_address_space

  tags = var.tags
}

# ─────────────────────────────────────────────────────────────
# Subnets (Dynamic creation based on subnet_configs)
# ─────────────────────────────────────────────────────────────
resource "azurerm_subnet" "subnets" {
  for_each = var.subnet_configs

  name                 = "subnet-${each.key}-${var.environment}"
  resource_group_name  = data.azurerm_resource_group.rg.name
  virtual_network_name = azurerm_virtual_network.main.name
  address_prefixes     = each.value.address_prefixes
  service_endpoints    = each.value.service_endpoints

  # Enable private endpoint network policies (required for private endpoints)
  private_endpoint_network_policies = "Disabled"

  depends_on = [azurerm_virtual_network.main]
}

# ─────────────────────────────────────────────────────────────
# Network Security Groups (NSGs) - One per subnet
# ─────────────────────────────────────────────────────────────
resource "azurerm_network_security_group" "nsgs" {
  for_each = var.subnet_configs

  name                = "nsg-${each.key}-${var.environment}"
  location            = data.azurerm_resource_group.rg.location
  resource_group_name = data.azurerm_resource_group.rg.name

  tags = var.tags

  depends_on = [azurerm_virtual_network.main]
}

# ─────────────────────────────────────────────────────────────
# NSG Rules: Function App Subnet (ALLOW inbound HTTPS)
# ─────────────────────────────────────────────────────────────
resource "azurerm_network_security_rule" "function_app_inbound" {
  count = contains(keys(var.subnet_configs), "function_app") ? 1 : 0

  name                        = "allow-https-inbound"
  priority                    = 100
  direction                   = "Inbound"
  access                      = "Allow"
  protocol                    = "Tcp"
  source_port_range           = "*"
  destination_port_range      = "443"
  source_address_prefix       = "*"
  destination_address_prefix  = "*"
  resource_group_name         = data.azurerm_resource_group.rg.name
  network_security_group_name = azurerm_network_security_group.nsgs["function_app"].name
}

resource "azurerm_network_security_rule" "function_app_outbound_cosmos" {
  count = contains(keys(var.subnet_configs), "function_app") ? 1 : 0

  name                        = "allow-cosmos-outbound"
  priority                    = 100
  direction                   = "Outbound"
  access                      = "Allow"
  protocol                    = "Tcp"
  source_port_range           = "*"
  destination_port_range      = "443"
  source_address_prefix       = "*"
  destination_address_prefix  = "CosmosDB"
  resource_group_name         = data.azurerm_resource_group.rg.name
  network_security_group_name = azurerm_network_security_group.nsgs["function_app"].name
}

resource "azurerm_network_security_rule" "function_app_outbound_keyvault" {
  count = contains(keys(var.subnet_configs), "function_app") ? 1 : 0

  name                        = "allow-keyvault-outbound"
  priority                    = 101
  direction                   = "Outbound"
  access                      = "Allow"
  protocol                    = "Tcp"
  source_port_range           = "*"
  destination_port_range      = "443"
  source_address_prefix       = "*"
  destination_address_prefix  = "KeyVault"
  resource_group_name         = data.azurerm_resource_group.rg.name
  network_security_group_name = azurerm_network_security_group.nsgs["function_app"].name
}

resource "azurerm_network_security_rule" "function_app_outbound_storage" {
  count = contains(keys(var.subnet_configs), "function_app") ? 1 : 0

  name                        = "allow-storage-outbound"
  priority                    = 102
  direction                   = "Outbound"
  access                      = "Allow"
  protocol                    = "Tcp"
  source_port_range           = "*"
  destination_port_range      = "443"
  source_address_prefix       = "*"
  destination_address_prefix  = "Storage"
  resource_group_name         = data.azurerm_resource_group.rg.name
  network_security_group_name = azurerm_network_security_group.nsgs["function_app"].name
}

# ─────────────────────────────────────────────────────────────
# NSG Rules: Private Endpoints Subnet
# ─────────────────────────────────────────────────────────────
resource "azurerm_network_security_rule" "private_endpoints_inbound" {
  count = contains(keys(var.subnet_configs), "private_endpoints") ? 1 : 0

  name                        = "allow-vnet-inbound"
  priority                    = 100
  direction                   = "Inbound"
  access                      = "Allow"
  protocol                    = "Tcp"
  source_port_range           = "*"
  destination_port_range      = "443"
  source_address_prefix       = "VirtualNetwork"
  destination_address_prefix  = "*"
  resource_group_name         = data.azurerm_resource_group.rg.name
  network_security_group_name = azurerm_network_security_group.nsgs["private_endpoints"].name
}

# ─────────────────────────────────────────────────────────────
# Associate NSGs with Subnets
# ─────────────────────────────────────────────────────────────
resource "azurerm_subnet_network_security_group_association" "main" {
  for_each = var.subnet_configs

  subnet_id                 = azurerm_subnet.subnets[each.key].id
  network_security_group_id = azurerm_network_security_group.nsgs[each.key].id

  depends_on = [
    azurerm_subnet.subnets,
    azurerm_network_security_group.nsgs
  ]
}
