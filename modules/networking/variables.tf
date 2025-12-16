# ─────────────────────────────────────────────────────────────
# Networking Module - Input Variables
# Defines VNet, subnets, NSGs, and network configuration
# ─────────────────────────────────────────────────────────────

variable "environment" {
  description = "Environment name"
  type        = string
}

variable "project_name" {
  description = "Project name for resource naming"
  type        = string
}

variable "resource_group_name" {
  description = "Resource group name"
  type        = string
}

variable "azure_region" {
  description = "Azure region"
  type        = string
}

variable "tags" {
  description = "Resource tags"
  type        = map(string)
}

variable "vnet_address_space" {
  description = "VNet address space (CIDR blocks)"
  type        = list(string)
  default     = ["10.0.0.0/16"]
}

variable "subnet_configs" {
  description = "Subnet configuration map"
  type = map(object({
    address_prefixes  = list(string)
    service_endpoints = list(string)
  }))
  
  default = {
    function_app = {
      address_prefixes  = ["10.0.1.0/24"]
      service_endpoints = ["Microsoft.Storage", "Microsoft.CosmosDB", "Microsoft.KeyVault"]
    }
    private_endpoints = {
      address_prefixes  = ["10.0.2.0/24"]
      service_endpoints = []
    }
  }
}

variable "enable_flow_logs" {
  description = "Enable network flow logs for security monitoring"
  type        = bool
  default     = true
}

variable "flow_logs_retention_days" {
  description = "Network flow logs retention period"
  type        = number
  default     = 30
}
