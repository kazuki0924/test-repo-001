# [Actions Organization Secrets]

# Manages GitHub Actions organization-level secrets.
# Organization全体で共有するGitHub Actionsシークレットを管理する。visibilityでアクセス範囲を制御。

resource "github_actions_organization_secret" "this" {
  # refs: https://registry.terraform.io/providers/integrations/github/latest/docs/resources/actions_organization_secret
  for_each = var.org_github_actions.secrets

  # (Required) Name of the secret.
  secret_name = each.key

  # (Required) Configures the access that repositories have to the organization secret. Must be one of all, private, or selected.
  visibility = each.value.visibility

  # (Optional) Plaintext value of the secret to be encrypted.
  plaintext_value = var.org_github_actions_secrets[each.key]
}

# Manages repository access to organization-level secrets (for visibility = "selected").
# visibility = "selected" のOrganizationシークレットにアクセス可能なrepositoryを管理する。

resource "github_actions_organization_secret_repositories" "this" {
  # refs: https://registry.terraform.io/providers/integrations/github/latest/docs/resources/actions_organization_secret_repositories
  depends_on = [github_actions_organization_secret.this]
  for_each = {
    for name, config in var.org_github_actions.secrets : name => config
    if config.visibility == "selected"
  }

  # (Required) Name of the actions organization secret.
  secret_name = each.key

  # (Required) List of IDs for the repositories that should be able to access the secret.
  selected_repository_ids = var.org_github_actions.selected_repository_ids
}

# [Actions Organization Variables]

# Manages GitHub Actions organization-level variables.
# Organization全体で共有するGitHub Actions変数を管理する。visibilityでアクセス範囲を制御。

resource "github_actions_organization_variable" "this" {
  # refs: https://registry.terraform.io/providers/integrations/github/latest/docs/resources/actions_organization_variable
  for_each = var.org_github_actions.variables

  # (Required) Name of the variable.
  variable_name = each.key

  # (Required) Configures the access that repositories have to the organization variable. Must be one of all, private, or selected.
  visibility = each.value.visibility

  # (Required) Value of the variable.
  value = each.value.value
}

# Manages repository access to organization-level variables (for visibility = "selected").
# visibility = "selected" のOrganization変数にアクセス可能なrepositoryを管理する。

resource "github_actions_organization_variable_repositories" "this" {
  # refs: https://registry.terraform.io/providers/integrations/github/latest/docs/resources/actions_organization_variable_repositories
  depends_on = [github_actions_organization_variable.this]
  for_each = {
    for name, config in var.org_github_actions.variables : name => config
    if config.visibility == "selected"
  }

  # (Required) Name of the actions organization variable.
  variable_name = each.key

  # (Required) List of IDs for the repositories that should be able to access the variable.
  selected_repository_ids = var.org_github_actions.selected_repository_ids
}

# [Actions Organization Workflow Permissions]

# Manages default workflow permissions and approval settings for the organization.
# OrganizationのGITHUB_TOKENデフォルト権限とPR承認設定を管理する。

resource "github_actions_organization_workflow_permissions" "this" {
  # refs: https://registry.terraform.io/providers/integrations/github/latest/docs/resources/actions_organization_workflow_permissions

  # (Required) The slug of the organization.
  organization_slug = var.common.github.org

  # (Optional) The default workflow permissions granted to the GITHUB_TOKEN when running workflows. Can be read or write. Defaults to read.
  default_workflow_permissions = var.org_workflow_permissions.default_workflow_permissions

  # (Optional) Whether GitHub Actions can approve pull request reviews. Defaults to false.
  can_approve_pull_request_reviews = var.org_workflow_permissions.can_approve_pull_request_reviews
}

# ============================================================================
# The following resources are commented out as there is no current use case.
# Uncomment and add corresponding variables as needed.
# 以下のリソースは現時点でユースケースがないためコメントアウト。
# 必要に応じてコメントを外し、対応するvariableを追加して使用してください。
# ============================================================================

# [Actions Organization Secret Repository (Singular)]
# Manages a single repository's access to an organization-level Actions secret.
# 個別のrepositoryに対してOrganizationシークレットへのアクセスを付与する。github_actions_organization_secret_repositoriesの単一repository版。
# refs: https://registry.terraform.io/providers/integrations/github/latest/docs/resources/actions_organization_secret_repository
# Purpose: Grant a single repository access to an organization secret when visibility is set to selected.
# 用途: visibility=selectedのOrganizationシークレットに対して個別repositoryのアクセスを管理する場合に使用する。
# Commented out: Organization secret repository access is managed in bulk via github_actions_organization_secret_repositories.
# コメントアウト理由: Organizationシークレットのrepositoryアクセスはgithub_actions_organization_secret_repositoriesで一括管理しているため不要。
#
# resource "github_actions_organization_secret_repository" "this" {
#   # refs: https://registry.terraform.io/providers/integrations/github/latest/docs/resources/actions_organization_secret_repository
#
#   # (Required) Name of the actions organization secret.
#   secret_name = "SECRET_NAME"
#
#   # (Required) ID of the repository that should be able to access the secret.
#   repository_id = 12345
# }

# [Actions Organization Variable Repository (Singular)]
# Manages a single repository's access to an organization-level Actions variable.
# 個別のrepositoryに対してOrganization変数へのアクセスを付与する。github_actions_organization_variable_repositoriesの単一repository版。
# refs: https://registry.terraform.io/providers/integrations/github/latest/docs/resources/actions_organization_variable_repository
# Purpose: Grant a single repository access to an organization variable when visibility is set to selected.
# 用途: visibility=selectedのOrganization変数に対して個別repositoryのアクセスを管理する場合に使用する。
# Commented out: Organization variable repository access is managed in bulk via github_actions_organization_variable_repositories.
# コメントアウト理由: Organization変数のrepositoryアクセスはgithub_actions_organization_variable_repositoriesで一括管理しているため不要。
#
# resource "github_actions_organization_variable_repository" "this" {
#   # refs: https://registry.terraform.io/providers/integrations/github/latest/docs/resources/actions_organization_variable_repository
#
#   # (Required) Name of the actions organization variable.
#   variable_name = "VARIABLE_NAME"
#
#   # (Required) ID of the repository that should be able to access the variable.
#   repository_id = 12345
# }

# [Actions Organization Permissions]
# Manages GitHub Actions permissions at the organization level.
# Organization全体のGitHub Actions実行ポリシーを管理する。使用可能なActionsの種類やrepositoryの制御を行う。
# refs: https://registry.terraform.io/providers/integrations/github/latest/docs/resources/actions_organization_permissions
# Purpose: Control which actions are allowed to run and which repositories can use GitHub Actions.
# 用途: Organization全体でGitHub Actionsの実行ポリシー(許可するActions、対象repository)を管理する場合に使用する。
# Commented out: Actions permissions are managed at the repository level via github_actions_repository_permissions.
# コメントアウト理由: Actionsの権限はrepositoryレベルのgithub_actions_repository_permissionsで管理しているため不要。
#
# resource "github_actions_organization_permissions" "this" {
#   # refs: https://registry.terraform.io/providers/integrations/github/latest/docs/resources/actions_organization_permissions
#
#   # (Required) The policy that controls the repositories in the organization that are allowed to run GitHub Actions. Can be one of: all, none, or selected.
#   enabled_repositories = "all"
#
#   # (Optional) The permissions policy that controls the actions that are allowed to run. Can be one of: all, local_only, or selected.
#   allowed_actions = "all"
#
#   # (Optional) Whether pinning to a specific SHA is required for all actions and reusable workflows.
#   sha_pinning_required = false
#
#   # (Optional) Sets the actions that are allowed in the organization. Only available when allowed_actions = selected.
#   # allowed_actions_config {
#   #   # (Required) Whether GitHub-owned actions are allowed in the organization.
#   #   github_owned_allowed = true
#   #
#   #   # (Optional) Specifies a list of string-matching patterns to allow specific action(s). Wildcards, tags, and SHAs are allowed.
#   #   patterns_allowed = []
#   #
#   #   # (Optional) Whether actions in GitHub Marketplace from verified creators are allowed.
#   #   verified_allowed = true
#   # }
#
#   # (Optional) Sets the list of selected repositories that are enabled for GitHub Actions. Only available when enabled_repositories = selected.
#   # enabled_repositories_config {
#   #   # (Required) List of repository IDs to enable for GitHub Actions.
#   #   repository_ids = [12345]
#   # }
# }

# [Actions Organization OIDC Subject Claim Customization Template]
# Manages the OIDC subject claim customization template for the organization.
# OrganizationレベルのOIDCサブジェクトクレームカスタマイズテンプレートを管理する。クラウドプロバイダーとの連携で使用。
# refs: https://registry.terraform.io/providers/integrations/github/latest/docs/resources/actions_organization_oidc_subject_claim_customization_template
# Purpose: Customize OIDC subject claims for cloud provider integration (e.g., AWS, Azure, GCP).
# 用途: クラウドプロバイダー(AWS、Azure、GCP等)との OIDC連携でサブジェクトクレームをカスタマイズする場合に使用する。
# Commented out: OIDC subject claim customization is not currently configured at the organization level.
# コメントアウト理由: 現時点ではOrganizationレベルのOIDCサブジェクトクレームカスタマイズが不要。
#
# resource "github_actions_organization_oidc_subject_claim_customization_template" "this" {
#   # refs: https://registry.terraform.io/providers/integrations/github/latest/docs/resources/actions_organization_oidc_subject_claim_customization_template
#
#   # (Required) A list of OpenID Connect claims.
#   include_claim_keys = ["repo", "context"]
# }

# [Actions Runner Group]
# Manages a GitHub Actions self-hosted runner group at the organization level.
# OrganizationレベルのGitHub Actionsセルフホストランナーグループを管理する。ランナーのアクセス制御やワークフロー制限を設定。
# refs: https://registry.terraform.io/providers/integrations/github/latest/docs/resources/actions_runner_group
# Purpose: Organize self-hosted runners into groups with access control and workflow restrictions.
# 用途: セルフホストランナーをグループに整理し、アクセス制御やワークフロー制限を設定する場合に使用する。
# Commented out: Self-hosted runner groups are not currently in use.
# コメントアウト理由: 現時点ではセルフホストランナーグループを使用していないため不要。
#
# resource "github_actions_runner_group" "this" {
#   # refs: https://registry.terraform.io/providers/integrations/github/latest/docs/resources/actions_runner_group
#
#   # (Required) Name of the runner group.
#   name = "my-runner-group"
#
#   # (Optional) Visibility of a runner group to organization repositories. Can be all, selected, or private.
#   visibility = "all"
#
#   # (Optional) IDs of the repositories which should be added to the runner group.
#   selected_repository_ids = []
#
#   # (Optional) Whether public repositories can be added to the runner group. Defaults to false.
#   allows_public_repositories = false
#
#   # (Optional) If true, the runner group will be restricted to running only the workflows specified in selected_workflows. Defaults to false.
#   restricted_to_workflows = false
#
#   # (Optional) List of workflows the runner group should be allowed to run. Only used when restricted_to_workflows is true.
#   selected_workflows = []
# }

# [Actions Hosted Runner]
# Manages a GitHub Actions hosted runner (GitHub-hosted larger runner) at the organization level.
# OrganizationレベルのGitHub Actionsホステッドランナー(GitHub管理の大規模ランナー)を管理する。
# refs: https://registry.terraform.io/providers/integrations/github/latest/docs/resources/actions_hosted_runner
# Purpose: Provision and manage GitHub-hosted larger runners for CI/CD workloads.
# 用途: CI/CDワークロード向けにGitHub管理の大規模ランナーをプロビジョニングする場合に使用する。
# Commented out: GitHub-hosted larger runners are not currently in use.
# コメントアウト理由: 現時点ではGitHubホステッドの大規模ランナーを使用していないため不要。
#
# resource "github_actions_hosted_runner" "this" {
#   # refs: https://registry.terraform.io/providers/integrations/github/latest/docs/resources/actions_hosted_runner
#
#   # (Required) Name of the hosted runner. Must be between 1 and 64 characters.
#   name = "my-hosted-runner"
#
#   # (Required) The runner image configuration block.
#   image {
#     # (Required) The ID of the runner image.
#     id = "2306"
#
#     # (Optional) The source of the image. Can be github, partner, or custom. Defaults to github.
#     source = "github"
#   }
#
#   # (Required) Machine size for the hosted runner (e.g., 4-core, 8-core).
#   size = "4-core"
#
#   # (Required) The runner group ID this runner belongs to.
#   runner_group_id = "1"
#
#   # (Optional) Maximum number of runners for auto-scaling.
#   maximum_runners = 10
#
#   # (Optional) Whether to enable static public IP for the runner. Defaults to false.
#   public_ip_enabled = false
#
#   # (Optional) Version designation for custom images only.
#   image_version = null
# }
