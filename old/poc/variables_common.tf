variable "common" {
  description = "Common configuration shared across all resources"
  sensitive   = false
  nullable    = false

  type = object({
    # (Optional) Prefix string for all resource names.
    prefix = optional(string, "project-a-dev-")
    # (Optional) Suffix string for all resource names.
    suffix = optional(string, "")
    # (Optional) Environment name (e.g., "dev", "stg", "prod").
    env = optional(string, "dev")

    # (Optional) AWS-related common configuration.
    aws = optional(object({
      # (Optional) AWS region for resource deployment.
      region = optional(string, "ap-northeast-1")
    }), {})
  })

  validation {
    condition     = contains(["dev", "stg", "prod"], var.common.env)
    error_message = "common.envは次のいずれかを指定してください: dev, stg, prod"
  }

  default = {
    prefix = "project-a-dev-"
    suffix = ""
    env    = "dev"
  }
}

variable "domain_name" {
  description = "The primary domain name used for configuring resources (e.g., example.com)"
  sensitive   = false
  nullable    = false
  type        = string

  validation {
    condition     = can(regex("^[a-z0-9][a-z0-9.-]+[a-z0-9]$", var.domain_name))
    error_message = "domain_nameは有効なドメイン名を指定してください"
  }

  default = "poc.example.com"
}
