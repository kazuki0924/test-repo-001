variable "vpc" {
  description = "Amazon Virtual Private Cloud (VPC) configuration"
  sensitive   = false
  nullable    = false

  type = object({
    # (Optional) Resource prefix for naming.
    resource_prefix = optional(string, "vpc-")
    # (Optional) Short identifier for the VPC.
    name_short = optional(string, "main")
    # (Optional) When true, use name_short directly as the AWS resource name instead of the full naming convention (prefix + resource_prefix + name_short + suffix).
    # trueの場合、フルネーミング規則の代わりにname_shortをそのままAWSリソース名として使用する。
    use_name_short_for_resource_name = optional(bool, false)
    # (Optional) The IPv4 CIDR block for the VPC.
    cidr_block = optional(string, "10.0.0.0/16")
    # (Optional) Whether to enable DNS hostnames in the VPC.
    enable_dns_hostnames = optional(bool, true)
    # (Optional) Whether to enable DNS support in the VPC.
    enable_dns_support = optional(bool, true)
    # (Optional) Number of public subnets to create.
    public_subnet_count = optional(number, 2)
    # (Optional) Number of private subnets to create.
    private_subnet_count = optional(number, 2)
  })

  validation {
    condition     = can(cidrhost(var.vpc.cidr_block, 0))
    error_message = "vpc.cidr_blockは有効なCIDRブロックを指定してください"
  }

  validation {
    condition     = var.vpc.public_subnet_count >= 1 && var.vpc.public_subnet_count <= 6
    error_message = "vpc.public_subnet_countは1〜6の範囲で指定してください"
  }

  validation {
    condition     = var.vpc.private_subnet_count >= 1 && var.vpc.private_subnet_count <= 6
    error_message = "vpc.private_subnet_countは1〜6の範囲で指定してください"
  }

  default = {
    name_short = "main"
    cidr_block = "10.0.0.0/16"
  }
}

variable "security_groups" {
  description = "Security groups configuration for ALB, ECS, and Aurora resources"
  sensitive   = false
  nullable    = false

  type = object({
    # (Optional) ALB Security Group configuration.
    alb = optional(object({
      # (Optional) Resource prefix for naming.
      resource_prefix = optional(string, "sg-alb-")
      # (Optional) Short identifier for the security group.
      name_short = optional(string, "alb")
      # (Optional) When true, use name_short directly as the AWS resource name instead of the full naming convention (prefix + resource_prefix + name_short + suffix).
      # trueの場合、フルネーミング規則の代わりにname_shortをそのままAWSリソース名として使用する。
      use_name_short_for_resource_name = optional(bool, false)
      # (Optional) Description of the security group.
      description = optional(string, "Security group for Application Load Balancer")
    }), {})

    # (Optional) ECS Tasks Security Group configuration.
    ecs = optional(object({
      # (Optional) Resource prefix for naming.
      resource_prefix = optional(string, "sg-ecs-")
      # (Optional) Short identifier for the security group.
      name_short = optional(string, "ecs")
      # (Optional) When true, use name_short directly as the AWS resource name instead of the full naming convention (prefix + resource_prefix + name_short + suffix).
      # trueの場合、フルネーミング規則の代わりにname_shortをそのままAWSリソース名として使用する。
      use_name_short_for_resource_name = optional(bool, false)
      # (Optional) Description of the security group.
      description = optional(string, "Security group for ECS tasks")
    }), {})

    # (Optional) Aurora PostgreSQL Security Group configuration.
    aurora = optional(object({
      # (Optional) Resource prefix for naming.
      resource_prefix = optional(string, "sg-aurora-")
      # (Optional) Short identifier for the security group.
      name_short = optional(string, "aurora")
      # (Optional) When true, use name_short directly as the AWS resource name instead of the full naming convention (prefix + resource_prefix + name_short + suffix).
      # trueの場合、フルネーミング規則の代わりにname_shortをそのままAWSリソース名として使用する。
      use_name_short_for_resource_name = optional(bool, false)
      # (Optional) Description of the security group.
      description = optional(string, "Security group for Aurora PostgreSQL")
    }), {})
  })

  default = {
    alb = {
      name_short  = "alb"
      description = "Security group for Application Load Balancer"
    }
    ecs = {
      name_short  = "ecs"
      description = "Security group for ECS tasks"
    }
    aurora = {
      name_short  = "aurora"
      description = "Security group for Aurora PostgreSQL"
    }
  }
}
