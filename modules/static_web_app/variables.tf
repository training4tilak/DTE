# ─────────────────────────────────────────────────────────────
# Static Web App Module - Input Variables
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

variable "static_web_app_name" {
  description = "Static Web App name"
  type        = string
}

variable "function_app_url" {
  description = "Function App API endpoint URL"
  type        = string
}

variable "sku" {
  description = "Static Web App SKU"
  type        = string
  default     = "Standard"
  validation {
    condition     = contains(["Free", "Standard"], var.sku)
    error_message = "SKU must be Free or Standard."
  }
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
