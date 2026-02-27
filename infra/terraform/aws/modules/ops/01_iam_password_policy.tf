# [IAM Password Policy]
# Manages the IAM account password policy for the AWS account.
# AWSアカウント全体のIAMパスワードポリシーを設定する。CISベンチマークに準拠したパスワード要件を強制する。

# [IAM Account Password Policy]
# Configures password complexity requirements and rotation policy for all IAM users.
# 全IAMユーザーに適用されるパスワードの複雑性要件とローテーションポリシーを設定する。
resource "aws_iam_account_password_policy" "this" {
  # refs: https://registry.terraform.io/providers/hashicorp/aws/latest/docs/resources/iam_account_password_policy
  count = !var.is_test ? 1 : 0 # Skip creation during tests / テスト時には作成しない

  # (Optional) Minimum length to require for user passwords.
  minimum_password_length = var.iam_password_policy.minimum_password_length

  # (Optional) Whether to require lowercase characters for user passwords.
  require_lowercase_characters = var.iam_password_policy.require_lowercase_characters

  # (Optional) Whether to require uppercase characters for user passwords.
  require_uppercase_characters = var.iam_password_policy.require_uppercase_characters

  # (Optional) Whether to require numbers for user passwords.
  require_numbers = var.iam_password_policy.require_numbers

  # (Optional) Whether to require symbols for user passwords.
  require_symbols = var.iam_password_policy.require_symbols

  # (Optional) Whether to allow users to change their own password.
  allow_users_to_change_password = var.iam_password_policy.allow_users_to_change_password

  # (Optional) The number of days that an user password is valid.
  max_password_age = var.iam_password_policy.max_password_age

  # (Optional) The number of previous passwords that users are prevented from reusing.
  password_reuse_prevention = var.iam_password_policy.password_reuse_prevention

  # (Optional) Whether users are prevented from setting a new password after their password has expired (i.e., require administrator reset).
  hard_expiry = var.iam_password_policy.hard_expiry
}
