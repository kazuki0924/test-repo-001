variable "s3_frontend" {
  description = "Amazon S3 configuration for frontend static assets"
  sensitive   = false
  nullable    = false

  type = object({
    # (Optional) Resource prefix for naming.
    resource_prefix = optional(string, "s3-")
    # (Optional) Short identifier for the S3 bucket.
    name_short = optional(string, "frontend")
    # (Optional) When true, use name_short directly as the AWS resource name instead of the full naming convention (prefix + resource_prefix + name_short + suffix).
    # trueの場合、フルネーミング規則の代わりにname_shortをそのままAWSリソース名として使用する。
    use_name_short_for_resource_name = optional(bool, false)

    # (Optional) Force destroy settings per environment.
    force_destroy = optional(object({
      # (Optional) Whether to force destroy in non-prod environments.
      non-prod = optional(bool, true)
      # (Optional) Whether to force destroy in prod environment.
      prod = optional(bool, false)
    }), {})
  })

  default = {
    name_short = "frontend"
  }
}

variable "acm" {
  description = "AWS Certificate Manager (ACM) SSL/TLS certificate configuration"
  sensitive   = false
  nullable    = false

  type = object({
    # (Optional) Resource prefix for naming.
    resource_prefix = optional(string, "acm-")
    # (Optional) Short identifier for the ACM certificate.
    name_short = optional(string, "main")
    # (Optional) When true, use name_short directly as the AWS resource name instead of the full naming convention (prefix + resource_prefix + name_short + suffix).
    # trueの場合、フルネーミング規則の代わりにname_shortをそのままAWSリソース名として使用する。
    use_name_short_for_resource_name = optional(bool, false)

    # (Optional) Timeout configurations per environment.
    timeouts = optional(object({
      # (Optional) Non-prod environment timeout settings.
      non-prod = optional(object({
        # (Optional) Timeout for certificate creation.
        create = optional(string, "10m")
      }), {})
      # (Optional) Prod environment timeout settings.
      prod = optional(object({
        # (Optional) Timeout for certificate creation.
        create = optional(string, "45m")
      }), {})
    }), {})
  })

  default = {
    name_short = "main"
  }
}

variable "alb" {
  description = "Application Load Balancer (ALB) configuration"
  sensitive   = false
  nullable    = false

  type = object({
    # (Optional) Resource prefix for naming.
    resource_prefix = optional(string, "alb-")
    # (Optional) Short identifier for the ALB.
    name_short = optional(string, "main")
    # (Optional) When true, use name_short directly as the AWS resource name instead of the full naming convention (prefix + resource_prefix + name_short + suffix).
    # trueの場合、フルネーミング規則の代わりにname_shortをそのままAWSリソース名として使用する。
    use_name_short_for_resource_name = optional(bool, false)
    # (Optional) Whether the ALB is internal (not exposed to the internet).
    internal = optional(bool, false)

    # (Optional) Deletion protection settings per environment.
    deletion_protection = optional(object({
      # (Optional) Whether deletion protection is enabled in non-prod environments.
      non-prod = optional(bool, false)
      # (Optional) Whether deletion protection is enabled in prod environment.
      prod = optional(bool, true)
    }), {})

    # (Optional) Target group configuration.
    target_group = optional(object({
      # (Optional) Resource prefix for naming.
      resource_prefix = optional(string, "tg-")
      # (Optional) Short identifier for the target group.
      name_short = optional(string, "backend")
      # (Optional) When true, use name_short directly as the AWS resource name instead of the full naming convention (prefix + resource_prefix + name_short + suffix).
      # trueの場合、フルネーミング規則の代わりにname_shortをそのままAWSリソース名として使用する。
      use_name_short_for_resource_name = optional(bool, false)
    }), {})
  })

  default = {
    name_short = "main"
    target_group = {
      name_short = "backend"
    }
  }
}

variable "ecr" {
  description = "Amazon Elastic Container Registry (ECR) configuration"
  sensitive   = false
  nullable    = false

  type = object({
    # (Optional) Resource prefix for naming.
    resource_prefix = optional(string, "ecr-")

    # (Optional) Backend repository configuration.
    backend = optional(object({
      # (Optional) Short identifier for the backend repository.
      name_short = optional(string, "backend")
      # (Optional) When true, use name_short directly as the AWS resource name instead of the full naming convention (prefix + resource_prefix + name_short + suffix).
      # trueの場合、フルネーミング規則の代わりにname_shortをそのままAWSリソース名として使用する。
      use_name_short_for_resource_name = optional(bool, false)
      # (Optional) Tag mutability setting. Valid values: MUTABLE, IMMUTABLE.
      image_tag_mutability = optional(string, "MUTABLE")
    }), {})
  })

  validation {
    condition     = contains(["MUTABLE", "IMMUTABLE"], var.ecr.backend.image_tag_mutability)
    error_message = "ecr.backend.image_tag_mutabilityは次のいずれかを指定してください: MUTABLE, IMMUTABLE"
  }

  default = {
    backend = {
      name_short = "backend"
    }
  }
}

variable "ecs" {
  description = "Amazon Elastic Container Service (ECS) configuration"
  sensitive   = false
  nullable    = false

  type = object({
    # (Optional) Resource prefix for naming.
    resource_prefix = optional(string, "ecs-")
    # (Optional) Short identifier for the ECS cluster.
    cluster_name_short = optional(string, "cluster")
    # (Optional) When true, use name_short directly as the AWS resource name instead of the full naming convention (prefix + resource_prefix + name_short + suffix).
    # trueの場合、フルネーミング規則の代わりにname_shortをそのままAWSリソース名として使用する。
    use_name_short_for_resource_name = optional(bool, false)
    # (Optional) Whether to enable Container Insights for the cluster.
    container_insights = optional(bool, true)

    # (Optional) Backend service configuration.
    backend = optional(object({
      # (Optional) Short identifier for the backend service.
      name_short = optional(string, "backend")
      # (Optional) When true, use name_short directly as the AWS resource name instead of the full naming convention (prefix + resource_prefix + name_short + suffix).
      # trueの場合、フルネーミング規則の代わりにname_shortをそのままAWSリソース名として使用する。
      use_name_short_for_resource_name = optional(bool, false)
      # (Optional) CloudWatch log retention period in days.
      log_retention_days = optional(number, 30)
      # (Optional) Number of CPU units for the Fargate task.
      cpu = optional(number, 256)
      # (Optional) Amount of memory (MiB) for the Fargate task.
      memory = optional(number, 512)
      # (Optional) Port on which the container listens.
      container_port = optional(number, 3000)
      # (Optional) Number of task instances to maintain.
      desired_count = optional(number, 1)
    }), {})
  })

  validation {
    condition = contains([
      1, 3, 5, 7, 14, 30, 60, 90, 120, 150, 180, 365, 400, 545, 731, 1096, 1827, 2192, 2557, 2922, 3288, 3653
    ], var.ecs.backend.log_retention_days)
    error_message = "ecs.backend.log_retention_daysは有効なCloudWatch Logsの保持期間を指定してください"
  }

  validation {
    condition     = var.ecs.backend.container_port >= 1 && var.ecs.backend.container_port <= 65535
    error_message = "ecs.backend.container_portは1〜65535の範囲で指定してください"
  }

  validation {
    condition     = var.ecs.backend.desired_count >= 0
    error_message = "ecs.backend.desired_countは0以上の値を指定してください"
  }

  default = {
    cluster_name_short = "cluster"
    backend = {
      name_short = "backend"
    }
  }
}

variable "aurora_pg" {
  description = "Amazon Aurora PostgreSQL configuration"
  sensitive   = false
  nullable    = false

  type = object({
    # (Optional) Resource prefix for naming.
    resource_prefix = optional(string, "aurora-pg-")
    # (Optional) Short identifier for the Aurora cluster.
    cluster_name_short = optional(string, "main")
    # (Optional) When true, use name_short directly as the AWS resource name instead of the full naming convention (prefix + resource_prefix + name_short + suffix).
    # trueの場合、フルネーミング規則の代わりにname_shortをそのままAWSリソース名として使用する。
    use_name_short_for_resource_name = optional(bool, false)
    # (Optional) Aurora PostgreSQL engine version.
    engine_version = optional(string, "16.4")
    # (Optional) Name of the database to create on cluster creation.
    database_name = optional(string, "app")
    # (Optional) Username for the master DB user.
    master_username = optional(string, "postgres")
    # (Optional) Port on which the DB accepts connections.
    port = optional(number, 5432)

    # (Optional) Instance configuration.
    instance = optional(object({
      # (Optional) Number of cluster instances.
      count = optional(number, 1)
      # (Optional) Instance class for the cluster instances.
      instance_class = optional(string, "db.t4g.medium")
    }), {})

    # (Optional) Number of days to retain automated backups.
    backup_retention_period = optional(number, 7)
    # (Optional) Daily time range for automated backups (UTC).
    preferred_backup_window = optional(string, "03:00-04:00")
    # (Optional) Weekly time range for system maintenance (UTC).
    preferred_maintenance_window = optional(string, "sun:04:00-sun:05:00")

    # (Optional) CloudWatch log retention period in days.
    log_retention_days = optional(number, 30)

    # (Optional) Deletion protection settings per environment.
    deletion_protection = optional(object({
      # (Optional) Whether deletion protection is enabled in non-prod environments.
      non-prod = optional(bool, false)
      # (Optional) Whether deletion protection is enabled in prod environment.
      prod = optional(bool, true)
    }), {})

    # (Optional) Skip final snapshot settings per environment.
    skip_final_snapshot = optional(object({
      # (Optional) Whether to skip final snapshot in non-prod environments.
      non-prod = optional(bool, true)
      # (Optional) Whether to skip final snapshot in prod environment.
      prod = optional(bool, false)
    }), {})
  })

  validation {
    condition     = var.aurora_pg.instance.count >= 1 && var.aurora_pg.instance.count <= 15
    error_message = "aurora_pg.instance.countは1〜15の範囲で指定してください"
  }

  validation {
    condition     = var.aurora_pg.port >= 1 && var.aurora_pg.port <= 65535
    error_message = "aurora_pg.portは1〜65535の範囲で指定してください"
  }

  validation {
    condition     = var.aurora_pg.backup_retention_period >= 1 && var.aurora_pg.backup_retention_period <= 35
    error_message = "aurora_pg.backup_retention_periodは1〜35の範囲で指定してください"
  }

  validation {
    condition = contains([
      1, 3, 5, 7, 14, 30, 60, 90, 120, 150, 180, 365, 400, 545, 731, 1096, 1827, 2192, 2557, 2922, 3288, 3653
    ], var.aurora_pg.log_retention_days)
    error_message = "aurora_pg.log_retention_daysは有効なCloudWatch Logsの保持期間を指定してください"
  }

  default = {
    cluster_name_short = "main"
    instance = {
      instance_class = "db.t4g.medium"
    }
  }
}

variable "cloudfront" {
  description = "Amazon CloudFront distribution configuration"
  sensitive   = false
  nullable    = false

  type = object({
    # (Optional) Resource prefix for naming.
    resource_prefix = optional(string, "cf-")
    # (Optional) Short identifier for the CloudFront distribution.
    name_short = optional(string, "main")
    # (Optional) When true, use name_short directly as the AWS resource name instead of the full naming convention (prefix + resource_prefix + name_short + suffix).
    # trueの場合、フルネーミング規則の代わりにname_shortをそのままAWSリソース名として使用する。
    use_name_short_for_resource_name = optional(bool, false)
    # (Optional) Price class for the distribution. Valid values: PriceClass_All, PriceClass_100, PriceClass_200.
    price_class = optional(string, "PriceClass_All")

    # (Optional) Origin Access Control configuration.
    oac = optional(object({
      # (Optional) Resource prefix for naming.
      resource_prefix = optional(string, "oac-")
      # (Optional) Short identifier for the OAC.
      name_short = optional(string, "frontend")
      # (Optional) When true, use name_short directly as the AWS resource name instead of the full naming convention (prefix + resource_prefix + name_short + suffix).
      # trueの場合、フルネーミング規則の代わりにname_shortをそのままAWSリソース名として使用する。
      use_name_short_for_resource_name = optional(bool, false)
    }), {})
  })

  validation {
    condition     = contains(["PriceClass_All", "PriceClass_100", "PriceClass_200"], var.cloudfront.price_class)
    error_message = "cloudfront.price_classは次のいずれかを指定してください: PriceClass_All, PriceClass_100, PriceClass_200"
  }

  default = {
    name_short  = "main"
    price_class = "PriceClass_All"
    oac = {
      name_short = "frontend"
    }
  }
}
