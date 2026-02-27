locals {
  environment_variables = flatten([
    for environment, variable in var.github_actions.variables.environment : [
      for key, value in variable : {
        environment = environment
        key         = key
        value       = value
      }
    ]
  ])
  environment_secrets = flatten([
    for environment, secret_keys in var.github_actions.secrets_keys.environment : [
      for key in secret_keys : {
        environment = environment
        key         = key
      }
    ]
  ])
}

# [Actions Variables & Secrets]

# Manages GitHub Actions repository-level variables.
# repositoryレベルのGitHub Actions変数を管理する。ワークフローで参照する設定値を一元管理。
resource "github_actions_variable" "this" {
  # refs: https://registry.terraform.io/providers/integrations/github/latest/docs/resources/actions_variable
  depends_on = [github_repository.this]
  for_each   = var.github_actions.variables.repository

  # (Required) Name of the repository.
  repository = github_repository.this.name

  # (Required) Name of the variable.
  variable_name = each.key

  # (Required) Value of the variable.
  value = each.value
}

# Manages GitHub Actions repository-level secrets.
# repositoryレベルのGitHub Actionsシークレットを管理する。secrets.github-actions.sops.ymlから読み込んだ平文値をプロバイダが暗号化して設定。
resource "github_actions_secret" "this" {
  # refs: https://registry.terraform.io/providers/integrations/github/latest/docs/resources/actions_secret
  depends_on = [github_repository.this]
  for_each   = var.github_actions.secrets_keys.repository

  # (Required) Name of the repository.
  repository = github_repository.this.name

  # (Required) Name of the secret.
  secret_name = each.value

  # (Optional) Plaintext value of the secret to be encrypted.
  plaintext_value = var.github_actions_secrets.repository[each.key]
}

# [Actions Environment Variables & Secrets]

# Manages GitHub Actions environment-level variables.
# 環境レベルのGitHub Actions変数を管理する。環境ごとに異なる設定値を注入。
resource "github_actions_environment_variable" "this" {
  # refs: https://registry.terraform.io/providers/integrations/github/latest/docs/resources/actions_environment_variable
  depends_on = [github_repository_environment.this]
  for_each = {
    for variable in local.environment_variables : "${variable.environment}-${variable.key}" => variable
  }

  # (Required) Name of the repository.
  repository = github_repository.this.name

  # (Required) Name of the environment.
  environment = each.value.environment

  # (Required) Name of the variable.
  variable_name = each.value.key

  # (Required) Value of the variable.
  value = each.value.value
}

# Manages GitHub Actions environment-level secrets.
# 環境レベルのGitHub Actionsシークレットを管理する。環境ごとの機密値を安全に管理。
resource "github_actions_environment_secret" "this" {
  # refs: https://registry.terraform.io/providers/integrations/github/latest/docs/resources/actions_environment_secret
  depends_on = [github_repository_environment.this]
  for_each = {
    for secret_key in local.environment_secrets : "${secret_key.environment}-${secret_key.key}" => secret_key
  }

  # (Required) Name of the repository.
  repository = github_repository.this.name

  # (Required) Name of the environment.
  environment = each.value.environment

  # (Required) Name of the secret.
  secret_name = each.value.key

  # (Optional) Encrypted value of the secret using the GitHub public key in Base64 format.
  encrypted_value = var.github_actions_secrets.environment[each.value.environment][each.value.key]
}

# [Actions Repository Access & Permissions]

# Manages the access level for reusable workflows in a GitHub repository.
# 再利用可能なワークフローのアクセスレベルを設定する。Organization内での共有を制御。
resource "github_actions_repository_access_level" "this" {
  # refs: https://registry.terraform.io/providers/integrations/github/latest/docs/resources/actions_repository_access_level
  depends_on = [github_repository.this]
  count      = var.github_actions.repository_access_level.enabled ? 1 : 0

  # (Required) The GitHub repository.
  repository = github_repository.this.name

  # (Required) Where the actions or reusable workflows of the repository may be used. Possible values are none, user, organization, or enterprise.
  access_level = var.github_actions.repository_access_level.access_level
}

# Manages GitHub Actions permissions for a repository.
# repositoryで使用を許可するGitHub Actionsの範囲を設定する。GitHub公式とVerified Creatorsのみ許可。
resource "github_actions_repository_permissions" "this" {
  # refs: https://registry.terraform.io/providers/integrations/github/latest/docs/resources/actions_repository_permissions
  depends_on = [github_repository.this]
  count      = var.github_actions.repository_permissions.enabled ? 1 : 0

  # (Required) The GitHub repository.
  repository = github_repository.this.name

  # (Optional) Should GitHub actions be enabled on this repository?
  enabled = true

  # (Optional) The permissions policy that controls the actions that are allowed to run. Can be one of: all, local_only, or selected.
  allowed_actions = "selected"

  # (Optional) Sets the actions that are allowed in a repository. Only available when allowed_actions = selected.
  allowed_actions_config {
    # (Required) Whether GitHub-owned actions are allowed in the repository.
    # GitHubが提供するActionsを許可
    github_owned_allowed = true
    # (Optional) Whether actions in GitHub Marketplace from verified creators are allowed.
    # 認定されたActionsを許可
    verified_allowed = true
  }
}

# ============================================================================
# The following resources are commented out as there is no current use case.
# Uncomment and add corresponding variables as needed.
# 以下のリソースは現時点でユースケースがないためコメントアウト。
# 必要に応じてコメントを外し、対応するvariableを追加して使用してください。
# ============================================================================

# [Actions Repository OIDC Subject Claim Customization Template]
# Manages the OIDC subject claim customization template for a repository.
# repositoryレベルのOIDCサブジェクトクレームカスタマイズテンプレートを管理する。クラウドプロバイダーとの連携で使用。
# refs: https://registry.terraform.io/providers/integrations/github/latest/docs/resources/actions_repository_oidc_subject_claim_customization_template
# Purpose: Customize OIDC subject claims for cloud provider integration at the repository level.
# 用途: repositoryレベルでクラウドプロバイダーとのOIDC連携のサブジェクトクレームをカスタマイズする場合に使用する。
# Commented out: OIDC subject claim customization is not currently configured at the repository level.
# コメントアウト理由: 現時点ではrepositoryレベルのOIDCサブジェクトクレームカスタマイズが不要。
#
# resource "github_actions_repository_oidc_subject_claim_customization_template" "this" {
#   # refs: https://registry.terraform.io/providers/integrations/github/latest/docs/resources/actions_repository_oidc_subject_claim_customization_template
#
#   # (Required) The name of the repository.
#   repository = github_repository.this.name
#
#   # (Required) Whether to use the default template. When true, include_claim_keys must not be set.
#   use_default = true
#
#   # (Optional) A list of OpenID Connect claims. Only used when use_default is false.
#   # include_claim_keys = ["repo", "context"]
# }

# [Workflow Repository Permissions]
# Manages GITHUB_TOKEN permissions for workflows in a repository.
# repositoryのワークフローにおけるGITHUB_TOKENのデフォルト権限を管理する。
# refs: https://registry.terraform.io/providers/integrations/github/latest/docs/resources/workflow_repository_permissions
# Purpose: Set default GITHUB_TOKEN permissions and control whether Actions can approve pull requests at the repository level.
# 用途: repositoryレベルでGITHUB_TOKENのデフォルト権限を設定し、ActionsによるPR承認の可否を制御する場合に使用する。
# Commented out: Workflow permissions are not currently managed via this separate resource.
# コメントアウト理由: 現時点ではワークフロー権限をこの個別リソースで管理していないため不要。
#
# resource "github_workflow_repository_permissions" "this" {
#   # refs: https://registry.terraform.io/providers/integrations/github/latest/docs/resources/workflow_repository_permissions
#
#   # (Required) The GitHub repository.
#   repository = github_repository.this.name
#
#   # (Optional) The default workflow permissions granted to the GITHUB_TOKEN when running workflows. Can be read or write.
#   default_workflow_permissions = "read"
#
#   # (Optional) Whether GitHub Actions can approve pull request reviews. Defaults to false.
#   can_approve_pull_request_reviews = false
# }
