output "account_ids" {
  description = "Organization account IDs (name_short => account_id)"
  value       = { for k, v in aws_organizations_account.this : k => v.id }
}

output "delegated_administrators" {
  description = "Delegated administrator registrations (key => { account_id, service_principal })"
  value = {
    for k, v in aws_organizations_delegated_administrator.this : k => {
      account_id        = v.account_id
      service_principal = v.service_principal
    }
  }
}

output "iam_account_alias" {
  description = "IAM account alias for the management account"
  value       = length(aws_iam_account_alias.this) > 0 ? aws_iam_account_alias.this[0].account_alias : null
}

output "iam_admin_user_name" {
  description = "IAM admin user name"
  value       = length(aws_iam_user.admin) > 0 ? aws_iam_user.admin[0].name : null
}

output "iam_admin_user_password" {
  description = "IAM admin user initial login password (only available on resource creation) / IAM管理者ユーザーの初回ログインパスワード(リソース作成時のみ取得可能)"
  sensitive   = true
  value       = length(aws_iam_user_login_profile.admin) > 0 ? aws_iam_user_login_profile.admin[0].password : null
}

output "console_login_url" {
  description = "AWS Management Console sign-in URL for the management account"
  value       = "https://${length(aws_iam_account_alias.this) > 0 ? aws_iam_account_alias.this[0].account_alias : data.aws_caller_identity.current.account_id}.signin.aws.amazon.com/console"
}

output "switch_role_urls" {
  description = "Switch role URLs for member accounts (name_short => URL)"
  value = {
    for k, v in aws_organizations_account.this : k => join("", [
      "https://signin.aws.amazon.com/switchrole",
      "?account=${v.id}",
      "&roleName=${coalesce(local.accounts[index(local.accounts[*].name_short, k)].role_name, "OrganizationAccountAccessRole")}",
      "&displayName=${k}",
    ])
  }
}
