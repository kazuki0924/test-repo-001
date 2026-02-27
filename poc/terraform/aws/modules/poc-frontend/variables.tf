variable "project_name" {
  description = "Project name used for resource naming"
  type        = string
}

variable "environment" {
  description = "Environment name (e.g. dev, staging, prod)"
  type        = string
}

variable "domain_name" {
  description = "Domain name for the app (e.g. app.example.com)"
  type        = string
}

variable "hosted_zone_name" {
  description = "Route53 hosted zone name (e.g. example.com)"
  type        = string
}

variable "tags" {
  description = "Tags to apply to all resources"
  type        = map(string)
  default = {
    Environment = "dev"
    Project     = "my-project"
  }
}

variable "api_origin_domain_name" {
  description = "Domain name of the ALB for API origin (e.g., my-alb-123.region.elb.amazonaws.com)"
  type        = string
  default     = ""
}
