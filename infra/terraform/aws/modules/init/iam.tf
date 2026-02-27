# [IAM (Identity & Access Management)]
# Manages IAM resources for GitHub Actions OIDC integration with AWS.
# GitHub ActionsからAWSリソースを操作するためのOIDC連携を構築する。長期的なクレデンシャルを使わず、短期トークンで安全にCI/CDパイプラインを実行可能にする。

# refs:
# stargate-welcome-guides: Setup Github OIDC in AWS
# https://portal.tmc-stargate.com/docs/default/component/stargate-welcome-guides/non-mandatory-docs/tool-docs/github-emu-actions/manuals/using-github-oidc-aws/#step-4-setting-up-github-actions-workflow
# OIDC Woven Sample Terraform Codes
# https://github.com/wp-prodsec/github-oidc-sample/blob/main/aws/oidc.tf

locals {
  iam_role = {
    name = var.github.oidc.iam_role.use_name_short_for_resource_name ? var.github.oidc.iam_role.name_short : "${var.common.prefix}${var.github.oidc.iam_role.resource_prefix}${var.github.oidc.iam_role.name_short}${var.common.suffix}"
  }
  oidc_provider = {
    name = "${var.github.oidc.provider_name}${var.common.suffix}"
  }
}

resource "aws_iam_openid_connect_provider" "github" {
  # refs: https://registry.terraform.io/providers/hashicorp/aws/latest/docs/resources/iam_openid_connect_provider

  # (Required) URL of the identity provider, corresponding to the iss claim.
  # Uses the GitHub OIDC provider URL to enable GitHub Actions workflows to assume AWS IAM roles without storing long-lived credentials.
  # GitHub OIDCプロバイダーURLを指定し、ActionsワークフローがAWS IAMロールを引き受けられるようにする。長期クレデンシャルの保存を不要にする。
  url = "https://${local.oidc_provider.name}"

  # (Required) List of client IDs (audiences) that identify the application registered with the OpenID Connect provider.
  # "sts.amazonaws.com" is the standard audience for GitHub Actions OIDC integration with AWS STS.
  # AWS STSとのWeb Identity Federationで必要な標準オーディエンス値。
  client_id_list = [
    "sts.amazonaws.com",
  ]

  # (Optional) List of server certificate thumbprints for the OpenID Connect (OIDC) identity provider's server certificate(s).
  # Explicitly configured as a defense-in-depth measure using GitHub's intermediate CA thumbprints.
  # AWSは独自のCAを使用するため実質的に省略可能だが、多層防御としてGitHubの中間CA証明書のthumbprintを明示的に設定する。
  # refs: https://github.blog/changelog/2023-06-27-github-actions-update-on-oidc-integration-with-aws/
  thumbprint_list = [
    "6938fd4d98bab03faadb97b34396831e3780aea1",
    "1c58a3a8518e8759bf075b76b750d4f2df264fcd"
  ]

  # (Optional) Map of resource tags for the IAM OIDC provider.
  tags = {
    Name      = local.oidc_provider.name
    NameShort = local.oidc_provider.name
    URL       = "https://${local.oidc_provider.name}"
  }

  lifecycle {
    ignore_changes = [
      tags["CreatedAt"],
      tags["CreatedDate"]
    ]
  }
}

# Generates an IAM policy document for OIDC-based trust relationship.
# GitHub ActionsがOIDCフェデレーション経由でIAMロールを引き受けるための信頼ポリシーを生成する。:subクレームで許可repositoryを制限する。
data "aws_iam_policy_document" "github_assume_role" {
  # refs: https://registry.terraform.io/providers/hashicorp/aws/latest/docs/data-sources/iam_policy_document

  statement {
    sid     = "GitHubActionsAssumeRole"
    effect  = "Allow"
    actions = ["sts:AssumeRoleWithWebIdentity"]

    principals {
      type        = "Federated"
      identifiers = [aws_iam_openid_connect_provider.github.arn]
    }

    # Using StringLike with the :sub claim to restrict role assumption to specific repositories.
    # :subクレームのワイルドカードパターンで、ロールを引き受け可能なrepositoryとブランチを制限する。
    condition {
      test     = "StringLike"
      variable = "${local.oidc_provider.name}:sub"
      values = ([
        for pattern in var.github.oidc.repository_allow_list :
        "repo:${var.common.github.org}/${pattern}"
      ])
    }
  }
}

# Manages an IAM role for GitHub Actions CI/CD workflows.
# GitHub Actionsワークフロー用のIAMロール。OIDC信頼ポリシーにより許可リストのrepositoryのみがこのロールを引き受けられる。
resource "aws_iam_role" "github_actions" {
  # refs: https://registry.terraform.io/providers/hashicorp/aws/latest/docs/resources/iam_role

  # (Optional, Forces new resource) Friendly name of the role. If omitted, Terraform will assign a random, unique name. Conflicts with name_prefix.
  name = local.iam_role.name

  # (Required) Policy that grants an entity permission to assume the role. Must be formatted as JSON.
  # Uses the OIDC assume role policy to restrict role assumption to allowed repositories only.
  # OIDC信頼ポリシーを適用し、許可リストのrepositoryのみがロールを引き受け可能にする。
  assume_role_policy = data.aws_iam_policy_document.github_assume_role.json

  # (Optional, Default: 3600) Maximum session duration in seconds between 3600 and 43200 (1-12 hours).
  # Using default 1-hour session duration; longer sessions increase the exposure window if credentials are compromised.
  # デフォルトの1時間セッション。GitHub Actionsのワークフローは通常これより短いため十分。
  max_session_duration = 3600

  # (Optional, Default: false) Whether to force detaching any policies the role has before destroying it.
  # Disabled to prevent accidental detachment of policies during destroy operations.
  # destroy時にポリシーが意図せずデタッチされるのを防止するため無効化。
  force_detach_policies = false

  # (Optional) Key-value mapping of tags for the IAM role.
  tags = {
    Name      = local.iam_role.name
    NameShort = var.github.oidc.iam_role.name_short
  }

  lifecycle {
    ignore_changes = [
      tags["CreatedAt"],
      tags["CreatedDate"]
    ]
  }
}

# Attaches IAM policies to the GitHub Actions role.
# GitHub Actionsロールに必要なIAMポリシーをアタッチする。デフォルトはPowerUserAccess+IAMFullAccess、Organization管理にはAdministratorAccessが必要。
resource "aws_iam_role_policy_attachment" "github_actions_policies" {
  # refs: https://registry.terraform.io/providers/hashicorp/aws/latest/docs/resources/iam_role_policy_attachment
  for_each = var.github.oidc.iam_role.policy_arns

  # (Required) The name of the IAM role to which the policy should be applied.
  role = aws_iam_role.github_actions.name

  # (Required) The ARN of the policy you want to apply.
  policy_arn = each.value
}

# ============================================================================
# The following resources are commented out as there is no current use case.
# Uncomment and add corresponding variables as needed.
# 以下のリソースは現時点でユースケースがないためコメントアウト。
# 必要に応じてコメントを外し、対応するvariableを追加して使用してください。
# ============================================================================

# [IAM (Identity & Access Management)]
# Provides an IAM policy resource for custom fine-grained permissions.
# カスタムIAMポリシーを作成する。AWS管理ポリシーでは不十分な場合に、最小権限の原則に基づいた独自ポリシーを定義する。
# refs: https://registry.terraform.io/providers/hashicorp/aws/latest/docs/resources/iam_policy
# Purpose: Create custom IAM policies when AWS managed policies grant overly broad permissions
#          for the GitHub Actions CI/CD role.
# 用途: AWS管理ポリシーが過剰な権限を付与する場合に、GitHub Actionsロール向けの
#       最小権限カスタムポリシーを作成する。
# Commented out: Currently using AWS managed policies (PowerUserAccess + IAMFullAccess) which
#                provide sufficient permissions for Terraform operations.
# コメントアウト理由: 現在はAWS管理ポリシーで十分なため不要。セキュリティ要件の厳格化に伴い
#                     最小権限ポリシーへの移行が必要になった際にコメントを外す。
#
# resource "aws_iam_policy" "github_actions_custom" {
#   # refs: https://registry.terraform.io/providers/hashicorp/aws/latest/docs/resources/iam_policy
#
#   # (Optional, Forces new resource) The name of the policy.
#   name = "${local.iam_role.name}-custom-policy"
#
#   # (Optional) Description of the IAM policy.
#   description = "Custom policy for GitHub Actions Terraform operations"
#
#   # (Required) The policy document as a JSON formatted string.
#   policy = data.aws_iam_policy_document.github_actions_custom.json
# }

# [IAM (Identity & Access Management)]
# Provides an IAM role permissions boundary for limiting maximum available permissions.
# IAMロールのパーミッションバウンダリを設定する。ロールに付与可能な最大権限を制限し、権限昇格を防止する。
# refs: https://registry.terraform.io/providers/hashicorp/aws/latest/docs/resources/iam_role
# Purpose: Set a permissions boundary on the GitHub Actions role to cap the maximum permissions,
#          preventing privilege escalation even if overly broad policies are attached.
# 用途: GitHub Actionsロールにパーミッションバウンダリを設定し、管理ポリシーで付与される
#       最大権限を制限する。組織のセキュリティポリシーで要求される場合に使用。
# Commented out: Permissions boundaries add complexity to IAM management and are not required
#                in the current setup where trusted CI/CD pipelines are the only consumers.
# コメントアウト理由: パーミッションバウンダリはIAM管理を複雑にするため、信頼されたCI/CDパイプラインのみが
#                     使用する現在の構成では不要。組織のセキュリティ要件で必要になった際にコメントを外す。
#
# resource "aws_iam_role" "github_actions_with_boundary" {
#   # refs: https://registry.terraform.io/providers/hashicorp/aws/latest/docs/resources/iam_role
#
#   # (Optional) ARN of the policy that is used to set the permissions boundary for the role.
#   permissions_boundary = aws_iam_policy.boundary.arn
# }

# ============================================================================
# The following resources are commented out as there is no current use case.
# Uncomment and add corresponding variables as needed.
# 以下のリソースは現時点でユースケースがないためコメントアウト。
# 必要に応じてコメントを外し、対応するvariableを追加して使用してください。
# ============================================================================

# [IAM (Identity & Access Management)]
# Provides an IAM policy resource for defining custom permissions.
# GitHub Actionsロールにカスタム権限を付与するためのIAMポリシーを定義する。
# refs: https://registry.terraform.io/providers/hashicorp/aws/latest/docs/resources/iam_policy
# Purpose: Create a custom IAM policy when AWS managed policies are insufficient
#          and fine-grained permissions for specific resources are needed.
# 用途: AWS管理ポリシーでは不十分な場合に、特定のリソースに対する細かい権限を
#       カスタムポリシーで定義する。
# Commented out: AWS managed policies (PowerUserAccess, IAMFullAccess) are sufficient for current needs.
# コメントアウト理由: 現時点ではAWS管理ポリシーで十分なため不要。
#                     特定リソースへの最小権限ポリシーが必要になった際にコメントを外す。
#
# resource "aws_iam_policy" "github_actions_custom" {
#   # refs: https://registry.terraform.io/providers/hashicorp/aws/latest/docs/resources/iam_policy
#
#   # (Optional) Friendly name of the policy.
#   name = "${local.iam_role.name}-custom-policy"
#
#   # (Optional) Description of the IAM policy.
#   description = "Custom policy for GitHub Actions"
#
#   # (Required) The policy document as a JSON string.
#   policy = data.aws_iam_policy_document.github_actions_custom.json
# }

# [IAM (Identity & Access Management)]
# Provides an IAM permissions boundary for the GitHub Actions role.
# GitHub Actionsロールの権限の上限を制限するPermissions Boundaryを設定する。
# refs: https://registry.terraform.io/providers/hashicorp/aws/latest/docs/resources/iam_role
# Purpose: Set a permissions boundary to limit the maximum permissions the role can have,
#          even if broader policies are attached.
# 用途: IAMロールに付与可能な最大権限を制限する。ポリシーアタッチによる権限昇格を防止する
#       セキュリティ対策として使用する。
# Commented out: Permissions boundaries are not yet enforced in the current environment.
# コメントアウト理由: 現時点ではPermissions Boundaryによる権限制限を適用していないため不要。
#                     セキュリティ要件が厳格化された際にコメントを外す。
#
# resource "aws_iam_role_permissions_boundary" "github_actions" {
#   # (Required) IAM role name.
#   role_name = aws_iam_role.github_actions.name
#
#   # (Required) IAM policy ARN to use as the permissions boundary.
#   permissions_boundary_arn = aws_iam_policy.permissions_boundary.arn
# }

