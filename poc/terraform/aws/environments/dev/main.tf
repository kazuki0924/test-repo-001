locals {
  common_tags = {
    Project     = var.project_name
    Environment = "dev"
    ManagedBy   = "terraform"
  }
}

# -----------------------------------------------------------------------------
# Frontend – S3 + CloudFront static site
# -----------------------------------------------------------------------------

module "poc_frontend" {
  source = "../../modules/poc-frontend"

  providers = {
    aws           = aws
    aws.us_east_1 = aws.us_east_1
  }

  project_name     = var.project_name
  environment      = "dev"
  domain_name      = var.domain_name
  hosted_zone_name = var.hosted_zone_name

  api_origin_domain_name = module.poc_api.alb_dns_name

  tags = local.common_tags
}

# -----------------------------------------------------------------------------
# API – VPC, ECR, ALB, ECS (Fargate)
# -----------------------------------------------------------------------------

module "poc_api" {
  source = "../../modules/poc-api"

  project_name = var.project_name
  environment  = "dev"

  vpc_cidr             = var.vpc_cidr
  availability_zones   = var.availability_zones
  public_subnet_cidrs  = var.public_subnet_cidrs
  private_subnet_cidrs = var.private_subnet_cidrs

  container_port    = var.container_port
  container_cpu     = var.container_cpu
  container_memory  = var.container_memory
  desired_count     = var.desired_count
  health_check_path = var.health_check_path

  container_environment = var.deploy_db ? [
    { name = "DB_HOST", value = module.poc_db[0].cluster_endpoint },
    { name = "DB_PORT", value = tostring(module.poc_db[0].port) },
    { name = "DB_NAME", value = module.poc_db[0].database_name },
    { name = "DB_USER", value = module.poc_db[0].master_username },
  ] : []

  container_secrets = var.deploy_db ? [
    { name = "DB_PASSWORD", valueFrom = "${module.poc_db[0].master_user_secret_arn}:password::" },
  ] : []

  container_secrets_arns = var.deploy_db ? [module.poc_db[0].master_user_secret_arn] : []

  tags = local.common_tags
}

# -----------------------------------------------------------------------------
# Batch – ECR, ECS (Fargate one-off tasks for email/SMS)
# Optional, controlled by deploy_batch variable
# -----------------------------------------------------------------------------

module "poc_batch" {
  count  = var.deploy_batch ? 1 : 0
  source = "../../modules/poc-batch"

  project_name = var.project_name
  environment  = "dev"

  vpc_id             = module.poc_api.vpc_id
  private_subnet_ids = module.poc_api.private_subnet_ids

  tags = local.common_tags
}

# -----------------------------------------------------------------------------
# Database – Aurora PostgreSQL (optional, controlled by deploy_db variable)
# -----------------------------------------------------------------------------

module "poc_db" {
  count  = var.deploy_db ? 1 : 0
  source = "../../modules/poc-db"

  project_name = var.project_name
  environment  = "dev"

  vpc_id                = module.poc_api.vpc_id
  private_subnet_ids    = module.poc_api.private_subnet_ids
  ecs_security_group_id = module.poc_api.ecs_security_group_id

  database_name       = var.database_name
  instance_class      = var.db_instance_class
  instance_count      = var.db_instance_count
  deletion_protection = false
  skip_final_snapshot = true

  tags = local.common_tags
}
