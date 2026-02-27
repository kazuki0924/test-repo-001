output "sso_start_url" {
  description = "AWS SSO start URL (dual-stack: supports both IPv4 and IPv6)"
  value       = "https://${local.sso_instance_id}.portal.${data.aws_region.current.id}.app.aws"
}

output "identity_store_users" {
  description = "Identity Center users (name_short => user_id)"
  value       = { for k, v in aws_identitystore_user.this : k => v.user_id }
}

output "identity_store_groups" {
  description = "Identity Center groups (name_short => group_id)"
  value       = { for k, v in aws_identitystore_group.this : k => v.group_id }
}
