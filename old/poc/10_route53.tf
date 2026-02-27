# [Route 53]
# Provides a Route 53 hosted zone resource for DNS management.
# ドメインのDNSレコードを管理するホストゾーン。CloudFrontディストリビューションへのルーティングを設定する。

resource "aws_route53_zone" "this" {
  # refs: https://registry.terraform.io/providers/hashicorp/aws/latest/docs/resources/route53_zone

  # (Required) This is the name of the hosted zone.
  name = var.domain_name

  # (Optional) A comment for the hosted zone.
  comment = "POC hosted zone for ${var.domain_name}"

  # (Optional) Whether to destroy all records in the zone when destroying the zone.
  force_destroy = var.common.env != "prod"

  # (Optional) A map of tags to assign to the zone.
  tags = {
    Name      = "${var.common.prefix}route53-${var.domain_name}${var.common.suffix}"
    NameShort = "route53-${var.domain_name}"
  }

  lifecycle {
    ignore_changes = [
      tags["CreatedAt"],
      tags["CreatedDate"]
    ]
  }
}

# Provides a Route 53 record for the apex domain pointing to CloudFront.
# ルートドメインをCloudFrontディストリビューションに向けるAliasレコード。
resource "aws_route53_record" "cloudfront_apex" {
  # refs: https://registry.terraform.io/providers/hashicorp/aws/latest/docs/resources/route53_record

  # (Required) The name of the record.
  name = var.domain_name

  # (Required) DNS record type.
  type = "A"

  # (Required) ID of the Route 53 hosted zone.
  zone_id = aws_route53_zone.this.zone_id

  # (Optional) Whether Route 53 can change existing records of the same name if found.
  allow_overwrite = true

  # Alias configuration - directs traffic to CloudFront distribution.
  alias {
    # (Required) DNS domain name of the target resource.
    name = aws_cloudfront_distribution.this.domain_name

    # (Required) Hosted zone ID of the target resource.
    zone_id = aws_cloudfront_distribution.this.hosted_zone_id

    # (Required) Whether Route 53 checks health of target resource.
    evaluate_target_health = false
  }
}

# Provides a Route 53 record for the www subdomain pointing to CloudFront.
# wwwサブドメインをCloudFrontディストリビューションに向けるAliasレコード。
resource "aws_route53_record" "cloudfront_www" {
  # refs: https://registry.terraform.io/providers/hashicorp/aws/latest/docs/resources/route53_record

  # (Required) The name of the record.
  name = "www.${var.domain_name}"

  # (Required) DNS record type.
  type = "A"

  # (Required) ID of the Route 53 hosted zone.
  zone_id = aws_route53_zone.this.zone_id

  # (Optional) Whether Route 53 can change existing records of the same name if found.
  allow_overwrite = true

  # Alias configuration.
  alias {
    # (Required) DNS domain name of the target resource.
    name = aws_cloudfront_distribution.this.domain_name

    # (Required) Hosted zone ID of the target resource.
    zone_id = aws_cloudfront_distribution.this.hosted_zone_id

    # (Required) Whether Route 53 checks health of target resource.
    evaluate_target_health = false
  }
}

output "route53_zone_id" {
  description = "The Route 53 hosted zone ID"
  value       = aws_route53_zone.this.zone_id
}

output "route53_name_servers" {
  description = "The Route 53 name servers for the hosted zone"
  value       = aws_route53_zone.this.name_servers
}

output "cloudfront_distribution_domain_name" {
  description = "The CloudFront distribution domain name"
  value       = aws_cloudfront_distribution.this.domain_name
}

output "cloudfront_distribution_id" {
  description = "The CloudFront distribution ID"
  value       = aws_cloudfront_distribution.this.id
}

output "alb_dns_name" {
  description = "The ALB DNS name"
  value       = aws_lb.this.dns_name
}

output "ecr_repository_url" {
  description = "The ECR repository URL for the backend"
  value       = aws_ecr_repository.backend.repository_url
}

output "ecs_cluster_name" {
  description = "The ECS cluster name"
  value       = aws_ecs_cluster.this.name
}

output "ecs_service_name" {
  description = "The ECS service name"
  value       = aws_ecs_service.backend.name
}

output "s3_frontend_bucket" {
  description = "The S3 bucket name for frontend assets"
  value       = aws_s3_bucket.frontend.bucket
}

output "vpc_id" {
  description = "The VPC ID"
  value       = aws_vpc.this.id
}

output "aurora_pg_cluster_endpoint" {
  description = "The writer endpoint of the Aurora PostgreSQL cluster"
  value       = aws_rds_cluster.aurora_pg.endpoint
}

output "aurora_pg_cluster_reader_endpoint" {
  description = "The reader endpoint of the Aurora PostgreSQL cluster"
  value       = aws_rds_cluster.aurora_pg.reader_endpoint
}

output "aurora_pg_cluster_port" {
  description = "The port of the Aurora PostgreSQL cluster"
  value       = aws_rds_cluster.aurora_pg.port
}

output "aurora_pg_cluster_database_name" {
  description = "The default database name of the Aurora PostgreSQL cluster"
  value       = aws_rds_cluster.aurora_pg.database_name
}

output "aurora_pg_cluster_master_username" {
  description = "The master username of the Aurora PostgreSQL cluster"
  value       = aws_rds_cluster.aurora_pg.master_username
  sensitive   = true
}
