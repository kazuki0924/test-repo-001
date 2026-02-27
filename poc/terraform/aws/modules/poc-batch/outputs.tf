output "ecr_repository_url" {
  description = "URL of the batch ECR repository"
  value       = aws_ecr_repository.batch.repository_url
}

output "ecr_repository_name" {
  description = "Name of the batch ECR repository"
  value       = aws_ecr_repository.batch.name
}

output "ecs_cluster_name" {
  description = "Name of the batch ECS cluster"
  value       = aws_ecs_cluster.batch.name
}

output "ecs_cluster_arn" {
  description = "ARN of the batch ECS cluster"
  value       = aws_ecs_cluster.batch.arn
}

output "send_email_task_definition_arn" {
  description = "ARN of the send-email ECS task definition"
  value       = aws_ecs_task_definition.send_email.arn
}

output "send_sms_task_definition_arn" {
  description = "ARN of the send-sms ECS task definition"
  value       = aws_ecs_task_definition.send_sms.arn
}

output "security_group_id" {
  description = "Security group ID of the batch ECS tasks"
  value       = aws_security_group.batch.id
}
