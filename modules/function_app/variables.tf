# ─────────────────────────────────────────────────────────────
# Function App Module - Input Variables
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

variable "function_app_name" {
  description = "Function App name"
  type        = string
  validation {
    condition     = length(var.function_app_name) >= 2 && length(var.function_app_name) <= 60
    error_message = "Function App name must be 2-60 characters."
  }
}

variable "storage_account_name" {
  description = "Storage account name"
  type        = string
  validation {
    condition     = length(var.storage_account_name) >= 3 && length(var.storage_account_name) <= 24
    error_message = "Storage account name must be 3-24 characters."
  }
}

variable "app_service_plan_name" {
  description = "App Service Plan name"
  type        = string
}

variable "runtime" {
  description = "Function App runtime"
  type        = string
  default     = "python"
  validation {
    condition     = contains(["python", "node", "dotnet", "powershell"], var.runtime)
    error_message = "Runtime must be python, node, dotnet, or powershell."
  }
}

variable "runtime_version" {
  description = "Runtime version"
  type        = string
  default     = "3.11"
}

variable "subnet_id" {
  description = "Subnet ID for VNet integration"
  type        = string
}

variable "enable_private_endpoint" {
  description = "Enable private endpoint"
  type        = bool
  default     = true
}

variable "private_endpoint_subnet_id" {
  description = "Subnet ID for private endpoint"
  type        = string
  default     = null
}

variable "cosmos_endpoint" {
  description = "Cosmos DB endpoint"
  type        = string
  default     = ""
}

variable "cosmos_database_name" {
  description = "Cosmos DB database name"
  type        = string
}

variable "cosmos_container_name" {
  description = "Cosmos DB container name"
  type        = string
}

variable "key_vault_id" {
  description = "Key Vault ID"
  type        = string
}

variable "enable_monitoring" {
  description = "Enable monitoring"
  type        = bool
  default     = true
}

variable "log_analytics_workspace_id" {
  description = "Log Analytics Workspace ID"
  type        = string
  default     = null
}

variable "enable_public_network_access" {
  description = "Allow public network access"
  type        = bool
  default     = false
}

variable "minimum_tls_version" {
  description = "Minimum TLS version"
  type        = string
  default     = "1.2"
  validation {
    condition     = contains(["1.0", "1.1", "1.2", "1.3"], var.minimum_tls_version)
    error_message = "Minimum TLS version must be one of: 1.0, 1.1, 1.2, 1.3."
  }
}

variable "always_on" {
  description = "Keep Function App always on"
  type        = bool
  default     = false
}

variable "app_settings" {
  description = "Additional app settings"
  type        = map(string)
  default     = {}
}
