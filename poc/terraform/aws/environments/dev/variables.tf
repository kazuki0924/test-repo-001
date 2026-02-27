# -----------------------------------------------------------------------------
# General
# -----------------------------------------------------------------------------

variable "project_name" {
  description = "Project name used for resource naming"
  type        = string
  default     = "poc"
}

# -----------------------------------------------------------------------------
# Frontend
# -----------------------------------------------------------------------------

variable "domain_name" {
  description = "Domain name for the app (e.g. app.example.com)"
  type        = string
}

variable "hosted_zone_name" {
  description = "Route53 hosted zone name (e.g. example.com)"
  type        = string
}

# -----------------------------------------------------------------------------
# API – Networking
# -----------------------------------------------------------------------------

variable "vpc_cidr" {
  description = "CIDR block for the VPC"
  type        = string
  default     = "10.0.0.0/16"
}

variable "availability_zones" {
  description = "Availability zones to deploy into"
  type        = list(string)
  default     = ["us-east-1a", "us-east-1b"]
}

variable "public_subnet_cidrs" {
  description = "CIDR blocks for public subnets"
  type        = list(string)
  default     = ["10.0.101.0/24", "10.0.102.0/24"]
}

variable "private_subnet_cidrs" {
  description = "CIDR blocks for private subnets"
  type        = list(string)
  default     = ["10.0.1.0/24", "10.0.2.0/24"]
}

# -----------------------------------------------------------------------------
# API – ECS
# -----------------------------------------------------------------------------

variable "container_port" {
  description = "Port the container listens on"
  type        = number
  default     = 8080
}

variable "container_cpu" {
  description = "CPU units for the ECS task (1024 = 1 vCPU)"
  type        = number
  default     = 256
}

variable "container_memory" {
  description = "Memory (MiB) for the ECS task"
  type        = number
  default     = 512
}

variable "desired_count" {
  description = "Desired number of ECS tasks"
  type        = number
  default     = 1
}

variable "health_check_path" {
  description = "ALB health check path"
  type        = string
  default     = "/health"
}

# -----------------------------------------------------------------------------
# Batch (optional)
# -----------------------------------------------------------------------------

variable "deploy_batch" {
  description = "Whether to deploy the batch processing module (email/SMS)"
  type        = bool
  default     = false
}

# -----------------------------------------------------------------------------
# Database (optional)
# -----------------------------------------------------------------------------

variable "deploy_db" {
  description = "Whether to deploy the Aurora PostgreSQL database"
  type        = bool
  default     = false
}

variable "database_name" {
  description = "Name of the default database to create"
  type        = string
  default     = "app"
}

variable "db_instance_class" {
  description = "Aurora instance class"
  type        = string
  default     = "db.t4g.medium"
}

variable "db_instance_count" {
  description = "Number of Aurora cluster instances"
  type        = number
  default     = 1
}
