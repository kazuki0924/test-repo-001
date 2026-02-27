# -----------------------------------------------------------------------------
# Frontend outputs
# -----------------------------------------------------------------------------

output "s3_bucket_name" {
  value = module.poc_frontend.s3_bucket_name
}

output "cloudfront_distribution_id" {
  value = module.poc_frontend.cloudfront_distribution_id
}

output "app_url" {
  value = module.poc_frontend.app_url
}

output "hosted_zone_name_servers" {
  description = "Set these NS records at your domain registrar"
  value       = module.poc_frontend.hosted_zone_name_servers
}

# -----------------------------------------------------------------------------
# API outputs
# -----------------------------------------------------------------------------

output "alb_dns_name" {
  value = module.poc_api.alb_dns_name
}

output "ecr_repository_url" {
  value = module.poc_api.ecr_repository_url
}

output "ecs_cluster_name" {
  value = module.poc_api.ecs_cluster_name
}

output "ecs_service_name" {
  value = module.poc_api.ecs_service_name
}

output "ecs_cluster_arn" {
  value = module.poc_api.ecs_cluster_arn
}

output "private_subnet_ids" {
  value = join(",", module.poc_api.private_subnet_ids)
}

output "ecs_security_group_id" {
  value = module.poc_api.ecs_security_group_id
}

# -----------------------------------------------------------------------------
# Migration outputs
# -----------------------------------------------------------------------------

output "migration_task_definition_arn" {
  value = module.poc_api.migration_task_definition_arn
}

# -----------------------------------------------------------------------------
# Batch outputs
# -----------------------------------------------------------------------------

output "batch_ecr_repository_url" {
  value = var.deploy_batch ? module.poc_batch[0].ecr_repository_url : ""
}

output "batch_ecs_cluster_arn" {
  value = var.deploy_batch ? module.poc_batch[0].ecs_cluster_arn : ""
}

output "send_email_task_definition_arn" {
  value = var.deploy_batch ? module.poc_batch[0].send_email_task_definition_arn : ""
}

output "send_sms_task_definition_arn" {
  value = var.deploy_batch ? module.poc_batch[0].send_sms_task_definition_arn : ""
}

output "batch_security_group_id" {
  value = var.deploy_batch ? module.poc_batch[0].security_group_id : ""
}

# -----------------------------------------------------------------------------
# Database outputs (only available when deploy_db = true)
# -----------------------------------------------------------------------------

output "db_endpoint" {
  value = var.deploy_db ? module.poc_db[0].cluster_endpoint : ""
}

output "db_reader_endpoint" {
  value = var.deploy_db ? module.poc_db[0].cluster_reader_endpoint : ""
}

output "db_name" {
  value = var.deploy_db ? module.poc_db[0].database_name : ""
}

output "db_port" {
  value = var.deploy_db ? module.poc_db[0].port : 0
}

output "db_master_username" {
  value = var.deploy_db ? module.poc_db[0].master_username : ""
}

output "db_master_user_secret_arn" {
  value     = var.deploy_db ? module.poc_db[0].master_user_secret_arn : ""
  sensitive = true
}
