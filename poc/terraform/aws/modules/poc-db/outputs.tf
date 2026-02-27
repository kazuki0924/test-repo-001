output "cluster_endpoint" {
  description = "Writer endpoint for the Aurora cluster"
  value       = aws_rds_cluster.aurora.endpoint
}

output "cluster_reader_endpoint" {
  description = "Reader endpoint for the Aurora cluster"
  value       = aws_rds_cluster.aurora.reader_endpoint
}

output "cluster_id" {
  description = "ID of the Aurora cluster"
  value       = aws_rds_cluster.aurora.id
}

output "cluster_arn" {
  description = "ARN of the Aurora cluster"
  value       = aws_rds_cluster.aurora.arn
}

output "database_name" {
  description = "Name of the default database"
  value       = aws_rds_cluster.aurora.database_name
}

output "master_username" {
  description = "Master username"
  value       = aws_rds_cluster.aurora.master_username
}

output "port" {
  description = "Port the cluster listens on"
  value       = aws_rds_cluster.aurora.port
}

output "security_group_id" {
  description = "Security group ID of the Aurora cluster"
  value       = aws_security_group.aurora.id
}

output "master_user_secret_arn" {
  description = "ARN of the Secrets Manager secret containing the master user password"
  value       = aws_rds_cluster.aurora.master_user_secret[0].secret_arn
}
