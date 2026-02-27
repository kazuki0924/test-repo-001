# [IAM MFA Enforcement]
# Manages IAM resources to enforce MFA for all IAM users.
# 全IAMユーザーに対してMFA(多要素認証)を強制する。MFA未設定のユーザーは自身のMFA設定とパスワード変更以外の操作を制限する。
#
# NOTE: This creates an IAM group with an inline policy that denies all actions except
# IAM self-management when MFA is not present. Add all IAM users to this group.
# MFA未設定時にIAMセルフ管理以外の全アクションを拒否するインラインポリシーを持つグループを作成する。
# 全IAMユーザーをこのグループに追加すること。

locals {
  iam_mfa = {
    group_name = var.iam_mfa.use_name_short_for_resource_name ? var.iam_mfa.name_short : "${var.common.prefix}${var.iam_mfa.resource_prefix}${var.iam_mfa.name_short}${var.common.suffix}"
  }
}

# [IAM Group]
# Creates an IAM group for MFA enforcement.
# MFA強制用のIAMグループを作成する。全IAMユーザーをこのグループに所属させることでMFAを強制する。
resource "aws_iam_group" "mfa_enforced" {
  # refs: https://registry.terraform.io/providers/hashicorp/aws/latest/docs/resources/iam_group
  count = !var.is_test ? 1 : 0 # Skip creation during tests / テスト時には作成しない

  # (Required) The group's name.
  name = local.iam_mfa.group_name

  # (Optional) Path in which to create the group.
  path = "/"
}

# Generates an IAM policy document that enforces MFA for all actions.
# MFA未設定時にIAMセルフ管理以外の全アクションを拒否するポリシードキュメントを生成する。
# refs:
# - https://docs.aws.amazon.com/IAM/latest/UserGuide/reference_policies_examples_aws_my-sec-creds-self-manage.html
# - https://docs.aws.amazon.com/IAM/latest/UserGuide/tutorial_users-self-manage-mfa-and-creds.html
data "aws_iam_policy_document" "mfa_enforcement" {
  # refs: https://registry.terraform.io/providers/hashicorp/aws/latest/docs/data-sources/iam_policy_document

  # Allow users to view their own account information
  # ユーザーが自身のアカウント情報を閲覧することを許可する
  statement {
    sid    = "AllowViewAccountInfo"
    effect = "Allow"
    actions = [
      "iam:GetAccountPasswordPolicy",
      "iam:ListVirtualMFADevices",
    ]
    resources = ["*"]
  }

  # Allow users to manage their own credentials and MFA
  # ユーザーが自身のクレデンシャルとMFAを管理することを許可する
  statement {
    sid    = "AllowManageOwnCredentials"
    effect = "Allow"
    actions = [
      "iam:ChangePassword",
      "iam:CreateAccessKey",
      "iam:DeleteAccessKey",
      "iam:GetAccessKeyLastUsed",
      "iam:GetUser",
      "iam:ListAccessKeys",
      "iam:UpdateAccessKey",
      "iam:CreateVirtualMFADevice",
      "iam:DeleteVirtualMFADevice",
      "iam:DeactivateMFADevice",
      "iam:EnableMFADevice",
      "iam:ListMFADevices",
      "iam:ResyncMFADevice",
    ]
    resources = [
      "arn:aws:iam::*:user/$${aws:username}",
      "arn:aws:iam::*:mfa/$${aws:username}",
    ]
  }

  # Deny all actions except IAM self-management when MFA is not present
  # MFA未認証の場合、IAMセルフ管理以外の全アクションを拒否する
  statement {
    sid    = "DenyAllExceptMFASelfManagement"
    effect = "Deny"
    not_actions = [
      "iam:ChangePassword",
      "iam:CreateVirtualMFADevice",
      "iam:DeleteVirtualMFADevice",
      "iam:EnableMFADevice",
      "iam:GetAccountPasswordPolicy",
      "iam:GetUser",
      "iam:ListMFADevices",
      "iam:ListVirtualMFADevices",
      "iam:ResyncMFADevice",
      "sts:GetSessionToken",
    ]
    resources = ["*"]

    condition {
      test     = "BoolIfExists"
      variable = "aws:MultiFactorAuthPresent"
      values   = ["false"]
    }
  }
}

# [IAM Group Policy]
# Attaches the MFA enforcement policy to the IAM group.
# MFA強制ポリシーをIAMグループにアタッチする。
resource "aws_iam_group_policy" "mfa_enforcement" {
  # refs: https://registry.terraform.io/providers/hashicorp/aws/latest/docs/resources/iam_group_policy
  count = !var.is_test ? 1 : 0 # Skip creation during tests / テスト時には作成しない

  # (Optional) The name of the policy.
  name = "${local.iam_mfa.group_name}-mfa-enforcement"

  # (Required) The IAM group to attach to the policy.
  group = aws_iam_group.mfa_enforced[0].name

  # (Required) The policy document. This is a JSON formatted string.
  policy = data.aws_iam_policy_document.mfa_enforcement.json
}
