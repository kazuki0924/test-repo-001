# [IAM (Identity & Access Management)]
# Manages an IAM admin user for the management (root) account.
# management(root)アカウント用のIAM管理者ユーザーを作成する。コンソールログインやCLI操作に使用する。
#
# NOTE: data "aws_caller_identity" "current" is defined in shared/data_common.tf (symlinked by terragrunt).
# コンソールログインURLの生成に使用する管理アカウントIDは、data_common.tfのdata sourceから取得する。

locals {
  iam_admin_user = {
    name = var.iam_admin_user.use_name_short_for_resource_name ? var.iam_admin_user.name_short : "${var.common.prefix}${var.iam_admin_user.resource_prefix}${var.iam_admin_user.name_short}${var.common.suffix}"
  }
}

# [IAM Account Alias]
# Sets the AWS account alias for the management account sign-in URL.
# 管理アカウントのサインインURLに使用するアカウントエイリアスを設定する。
resource "aws_iam_account_alias" "this" {
  # refs: https://registry.terraform.io/providers/hashicorp/aws/latest/docs/resources/iam_account_alias
  count = !var.is_test && var.iam_admin_user.account_alias != null ? 1 : 0 # Skip when not configured or during tests

  # (Required) The account alias.
  account_alias = var.iam_admin_user.account_alias
}

# [IAM User]
# Creates an IAM admin user in the management account.
# 管理アカウントにIAM管理者ユーザーを作成する。
resource "aws_iam_user" "admin" {
  # refs: https://registry.terraform.io/providers/hashicorp/aws/latest/docs/resources/iam_user
  count = !var.is_test ? 1 : 0 # Skip creation during tests / テスト時には作成しない

  # (Required) The user's name.
  name = local.iam_admin_user.name

  # (Optional) Key-value map of tags for the IAM user.
  tags = {
    Name      = local.iam_admin_user.name
    NameShort = var.iam_admin_user.name_short
  }

  lifecycle {
    ignore_changes = [
      tags["CreatedAt"],
      tags["CreatedDate"]
    ]
  }
}

# [IAM User Login Profile]
# Creates a login profile (console password) for the IAM admin user.
# IAM管理者ユーザーのコンソールログインパスワードを作成する。初回ログイン時にパスワード変更を強制する。
resource "aws_iam_user_login_profile" "admin" {
  # refs: https://registry.terraform.io/providers/hashicorp/aws/latest/docs/resources/iam_user_login_profile
  count = !var.is_test ? 1 : 0 # Skip creation during tests / テスト時には作成しない

  # (Required) The IAM user's name.
  user = aws_iam_user.admin[0].name

  # (Optional) The length of the generated password on resource creation. Only applies on resource creation. Defaults to 20.
  password_length = var.iam_admin_user.login_profile.password_length

  # (Optional) Whether the user should be forced to reset the generated password on resource creation. Only applies on resource creation. Defaults to true.
  password_reset_required = var.iam_admin_user.login_profile.password_reset_required

  lifecycle {
    ignore_changes = [
      password_length,
      password_reset_required,
    ]
  }
}

# [IAM User Policy Attachment]
# Attaches IAM policies to the admin user.
# 管理者ユーザーにIAMポリシーをアタッチする。
resource "aws_iam_user_policy_attachment" "admin" {
  # refs: https://registry.terraform.io/providers/hashicorp/aws/latest/docs/resources/iam_user_policy_attachment
  for_each = {
    for arn in var.iam_admin_user.policy_arns : arn => arn
    if !var.is_test # Skip creation during tests / テスト時には作成しない
  }

  # (Required) The user the policy should be applied to.
  user = aws_iam_user.admin[0].name

  # (Required) The ARN of the policy you want to apply.
  policy_arn = each.value
}
