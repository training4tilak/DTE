# ─────────────────────────────────────────────────────────────
# Cosmos DB Module - Input Variables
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

variable "cosmos_account_name" {
  description = "Cosmos DB account name"
  type        = string
  validation {
    condition     = length(var.cosmos_account_name) >= 3 && length(var.cosmos_account_name) <= 31
    error_message = "Cosmos DB account name must be 3-31 characters."
  }
}

variable "database_name" {
  description = "Cosmos DB database name"
  type        = string
  default     = "employeedb"
}

variable "container_name" {
  description = "Cosmos DB container name"
  type        = string
  default     = "employees"
}

variable "partition_key_path" {
  description = "Partition key path"
  type        = string
  default     = "/departmentId"
}

variable "throughput" {
  description = "Provisioned throughput in RUs"
  type        = number
  default     = 400
  validation {
    condition     = var.throughput >= 400 && var.throughput <= 1000000
    error_message = "Throughput must be between 400 and 1,000,000 RUs."
  }
}

variable "enable_autoscale" {
  description = "Enable autoscaling"
  type        = bool
  default     = false
}

variable "autoscale_max_throughput" {
  description = "Maximum throughput for autoscaling"
  type        = number
  default     = 4000
}

variable "enable_automatic_failover" {
  description = "Enable automatic failover"
  type        = bool
  default     = true
}

variable "consistency_level" {
  description = "Default consistency level"
  type        = string
  default     = "Session"
  validation {
    condition     = contains(["Strong", "BoundedStaleness", "Session", "ConsistentPrefix", "Eventual"], var.consistency_level)
    error_message = "Invalid consistency level."
  }
}

variable "backup_retention_days" {
  description = "Backup retention period in days"
  type        = number
  default     = 30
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

variable "enable_public_network_access" {
  description = "Allow public network access"
  type        = bool
  default     = false
}

variable "log_analytics_workspace_id" {
  description = "Log Analytics Workspace ID"
  type        = string
  default     = null
}

variable "enable_monitoring" {
  description = "Enable monitoring and diagnostics"
  type        = bool
  default     = true
}

variable "managed_identities_access" {
  description = "List of managed identity IDs to grant access"
  type        = list(string)
  default     = []
}
