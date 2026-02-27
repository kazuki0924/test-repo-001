# ============================================================================
# The following resources are commented out as there is no current use case.
# Uncomment and add corresponding variables as needed.
# 以下のリソースは現時点でユースケースがないためコメントアウト。
# 必要に応じてコメントを外し、対応するvariableを追加して使用してください。
# ============================================================================

# [Enterprise Actions Permissions]
# Manages GitHub Actions permissions at the enterprise level.
# EnterpriseレベルのGitHub Actions実行ポリシーを管理する。許可するActionsの種類やOrganizationの制御を行う。
# refs: https://registry.terraform.io/providers/integrations/github/latest/docs/resources/enterprise_actions_permissions
# Purpose: Control which actions are allowed to run and which organizations can use GitHub Actions at the enterprise level.
# 用途: Enterprise全体でGitHub Actionsの実行ポリシー(許可するActions、対象Organization)を管理する場合に使用する。
# Commented out: Enterprise-level Actions permissions are not currently managed via Terraform.
# コメントアウト理由: 現時点ではEnterpriseレベルのActions権限をTerraformで管理していないため不要。
#
# resource "github_enterprise_actions_permissions" "this" {
#   # refs: https://registry.terraform.io/providers/integrations/github/latest/docs/resources/enterprise_actions_permissions
#
#   # (Required) The slug of the enterprise.
#   enterprise_slug = "my-enterprise"
#
#   # (Required) The policy that controls the organizations in the enterprise that are allowed to run GitHub Actions. Can be one of: all, none, or selected.
#   enabled_organizations = "all"
#
#   # (Optional) The permissions policy that controls the actions that are allowed to run. Can be one of: all, local_only, or selected.
#   allowed_actions = "all"
#
#   # (Optional) Sets the actions that are allowed in the enterprise. Only available when allowed_actions = selected.
#   # allowed_actions_config {
#   #   # (Required) Whether GitHub-owned actions are allowed in the enterprise.
#   #   github_owned_allowed = true
#   #
#   #   # (Optional) Specifies a list of string-matching patterns to allow specific action(s).
#   #   patterns_allowed = []
#   #
#   #   # (Optional) Whether actions in GitHub Marketplace from verified creators are allowed.
#   #   verified_allowed = true
#   # }
#
#   # (Optional) Sets the list of selected organizations that are enabled for GitHub Actions. Only available when enabled_organizations = selected.
#   # enabled_organizations_config {
#   #   # (Required) List of organization IDs to enable for GitHub Actions.
#   #   organization_ids = [12345]
#   # }
# }

# [Enterprise Actions Runner Group]
# Manages a GitHub Actions self-hosted runner group at the enterprise level.
# EnterpriseレベルのGitHub Actionsセルフホストランナーグループを管理する。Organization間でランナーを共有する。
# refs: https://registry.terraform.io/providers/integrations/github/latest/docs/resources/enterprise_actions_runner_group
# Purpose: Organize self-hosted runners into groups at the enterprise level for cross-organization sharing.
# 用途: Enterprise全体でセルフホストランナーをグループに整理し、Organization間で共有する場合に使用する。
# Commented out: Enterprise-level runner groups are not currently in use.
# コメントアウト理由: 現時点ではEnterpriseレベルのランナーグループを使用していないため不要。
#
# resource "github_enterprise_actions_runner_group" "this" {
#   # refs: https://registry.terraform.io/providers/integrations/github/latest/docs/resources/enterprise_actions_runner_group
#
#   # (Required) The slug of the enterprise.
#   enterprise_slug = "my-enterprise"
#
#   # (Required) Name of the runner group.
#   name = "my-enterprise-runner-group"
#
#   # (Required) Visibility of a runner group to enterprise organizations.
#   visibility = "all"
#
#   # (Optional) IDs of the organizations which should be added to the runner group.
#   selected_organization_ids = []
#
#   # (Optional) Whether public repositories can be added to the runner group. Defaults to false.
#   allows_public_repositories = false
#
#   # (Optional) If true, the runner group will be restricted to running only the workflows specified. Defaults to false.
#   restricted_to_workflows = false
#
#   # (Optional) List of workflows the runner group should be allowed to run.
#   selected_workflows = []
# }

# [Enterprise Actions Workflow Permissions]
# Manages default workflow permissions and approval settings at the enterprise level.
# EnterpriseのGITHUB_TOKENデフォルト権限とPR承認設定を管理する。
# refs: https://registry.terraform.io/providers/integrations/github/latest/docs/resources/enterprise_actions_workflow_permissions
# Purpose: Set default GITHUB_TOKEN permissions and control whether Actions can approve pull requests at the enterprise level.
# 用途: Enterprise全体のGITHUB_TOKENデフォルト権限を設定し、ActionsによるPR承認の可否を制御する場合に使用する。
# Commented out: Enterprise-level workflow permissions are not currently managed via Terraform.
# コメントアウト理由: 現時点ではEnterpriseレベルのワークフロー権限をTerraformで管理していないため不要。
#
# resource "github_enterprise_actions_workflow_permissions" "this" {
#   # refs: https://registry.terraform.io/providers/integrations/github/latest/docs/resources/enterprise_actions_workflow_permissions
#
#   # (Required) The slug of the enterprise.
#   enterprise_slug = "my-enterprise"
#
#   # (Optional) The default workflow permissions granted to the GITHUB_TOKEN when running workflows. Can be read or write. Defaults to read.
#   default_workflow_permissions = "read"
#
#   # (Optional) Whether GitHub Actions can approve pull request reviews. Defaults to false.
#   can_approve_pull_request_reviews = false
# }

# [Enterprise Security Analysis Settings]
# Manages security analysis settings at the enterprise level.
# Enterpriseのセキュリティ分析設定を管理する。新規repositoryに対するセキュリティ機能の自動有効化を制御する。
# refs: https://registry.terraform.io/providers/integrations/github/latest/docs/resources/enterprise_security_analysis_settings
# Purpose: Configure enterprise-wide security analysis settings for new repositories.
# 用途: Enterprise全体で新規repositoryに対するセキュリティ分析設定を構成する場合に使用する。
# Commented out: Enterprise-level security analysis settings are not currently managed via Terraform.
# コメントアウト理由: 現時点ではEnterpriseレベルのセキュリティ分析設定をTerraformで管理していないため不要。
#
# resource "github_enterprise_security_analysis_settings" "this" {
#   # refs: https://registry.terraform.io/providers/integrations/github/latest/docs/resources/enterprise_security_analysis_settings
#
#   # (Required) The slug of the enterprise.
#   enterprise_slug = "my-enterprise"
#
#   # (Optional) Whether GitHub Advanced Security is automatically enabled for new repositories. Defaults to false.
#   advanced_security_enabled_for_new_repositories = false
#
#   # (Optional) Whether secret scanning is automatically enabled for new repositories. Defaults to false.
#   secret_scanning_enabled_for_new_repositories = false
#
#   # (Optional) Whether secret scanning push protection is automatically enabled for new repositories. Defaults to false.
#   secret_scanning_push_protection_enabled_for_new_repositories = false
#
#   # (Optional) Custom URL for secret scanning push protection bypass instructions.
#   secret_scanning_push_protection_custom_link = null
#
#   # (Optional) Whether secret scanning validity checks are enabled. Defaults to false.
#   secret_scanning_validity_checks_enabled = false
# }

# [EMU Group Mapping]
# Manages Enterprise Managed Users (EMU) external group mappings to GitHub teams.
# Enterprise Managed Users(EMU)の外部グループマッピングを管理する。外部IdPグループとGitHubチームの紐付けを行う。
# refs: https://registry.terraform.io/providers/integrations/github/latest/docs/resources/emu_group_mapping
# Purpose: Map external identity provider groups to GitHub teams for EMU organizations.
# 用途: EMU組織で外部IdPグループをGitHubチームにマッピングする場合に使用する。
# Commented out: Enterprise Managed Users are not currently in use.
# コメントアウト理由: 現時点ではEnterprise Managed Usersを使用していないため不要。
#
# resource "github_emu_group_mapping" "this" {
#   # refs: https://registry.terraform.io/providers/integrations/github/latest/docs/resources/emu_group_mapping
#
#   # (Required) Slug of the GitHub team.
#   team_slug = "my-team"
#
#   # (Required) Integer corresponding to the external group ID to be linked.
#   group_id = 12345
# }
