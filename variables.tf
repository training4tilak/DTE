# ─────────────────────────────────────────────────────────────
# Root Module - Global Variables
# These variables are shared across all modules and environments
# ─────────────────────────────────────────────────────────────

variable "environment" {
  description = "Environment name (dev, staging, prod)"
  type        = string
  validation {
    condition     = contains(["dev", "staging", "prod"], var.environment)
    error_message = "Environment must be dev, staging, or prod."
  }
}

variable "azure_region" {
  description = "Azure region for resource deployment"
  type        = string
  default     = "eastus2"
}

variable "project_name" {
  description = "Project name used for naming resources"
  type        = string
  validation {
    condition     = length(var.project_name) <= 20 && can(regex("^[a-z0-9-]+$", var.project_name))
    error_message = "Project name must be lowercase alphanumeric and hyphens, max 20 chars."
  }
}

variable "tags" {
  description = "Common tags to apply to all resources"
  type        = map(string)
  default = {
    ManagedBy   = "Terraform"
    CreatedDate = "2025-12-16"
  }
}

variable "enable_private_endpoints" {
  description = "Enable private endpoints for all services (enterprise security best practice)"
  type        = bool
  default     = true
}

variable "cosmos_db_throughput" {
  description = "Cosmos DB provisioned throughput (RUs). Use 400 for dev, 1000+ for prod"
  type        = number
  default     = 400
  validation {
    condition     = var.cosmos_db_throughput >= 400 && var.cosmos_db_throughput <= 1000000
    error_message = "Cosmos DB throughput must be between 400 and 1,000,000 RUs."
  }
}

variable "enable_autoscale" {
  description = "Enable autoscaling for Cosmos DB (recommended for prod)"
  type        = bool
  default     = false
}

variable "autoscale_max_throughput" {
  description = "Maximum throughput for autoscaling (RUs)"
  type        = number
  default     = 4000
  validation {
    condition     = var.autoscale_max_throughput >= 1000 && var.autoscale_max_throughput <= 1000000
    error_message = "Max autoscale throughput must be between 1,000 and 1,000,000 RUs."
  }
}

variable "function_app_runtime" {
  description = "Function App runtime (python, node, dotnet, powershell)"
  type        = string
  default     = "python"
  validation {
    condition     = contains(["python", "node", "dotnet", "powershell"], var.function_app_runtime)
    error_message = "Function App runtime must be python, node, dotnet, or powershell."
  }
}

variable "function_app_runtime_version" {
  description = "Function App runtime version"
  type        = string
  default     = "3.11"
}

variable "enable_monitoring" {
  description = "Enable Application Insights monitoring"
  type        = bool
  default     = true
}

variable "log_retention_days" {
  description = "Log retention period in days"
  type        = number
  default     = 30
  validation {
    condition     = var.log_retention_days > 0 && var.log_retention_days <= 730
    error_message = "Log retention must be between 1 and 730 days."
  }
}
