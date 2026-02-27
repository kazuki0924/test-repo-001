output "kms_key_arns" {
  description = "KMS primary key ARNs (name_short => ARN)"
  value       = module.kms.kms_key_arns
}

output "kms_replica_key_arns" {
  description = "KMS replica key ARNs (name_short => ARN)"
  value       = module.kms.kms_replica_key_arns
}

output "sops_kms_arn" {
  description = "Comma-separated KMS ARNs for SOPS (primary + replica)"
  value       = join(",", compact(concat(values(module.kms.kms_key_arns), values(module.kms.kms_replica_key_arns))))
}
