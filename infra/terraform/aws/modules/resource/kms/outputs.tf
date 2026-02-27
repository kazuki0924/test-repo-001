output "kms_key_arns" {
  description = "KMS primary key ARNs (name_short => ARN)"
  value       = { for k, v in aws_kms_key.sops : k => v.arn }
}

output "kms_replica_key_arns" {
  description = "KMS replica key ARNs (name_short => ARN)"
  value       = { for k, v in aws_kms_replica_key.sops : k => v.arn }
}
