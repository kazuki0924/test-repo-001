# [Organization Settings]

# Manages GitHub organization-level settings and policies.
# GitHub組織のセキュリティ設定・メンバー権限・repositoryデフォルト設定を一元管理する。
#
# Phase-based organization policies:
# - IN_ACTIVE_DEVELOPMENT: メンバー権限は寛容。デリバリー速度を優先する。
#   - メンバーはrepository作成・private repoのfork可能
#   - web commit signoffは不要
# - MAINTENANCE: 厳格なセキュリティポリシー。DevSecOps成熟度最大レベルを目指す。
#   - メンバーのrepository作成を制限
#   - private repoのforkを禁止
#   - web commit signoffを必須化

locals {
  is_maintenance = var.common.github.phase == "MAINTENANCE"
}

resource "github_organization_settings" "this" {
  # refs: https://registry.terraform.io/providers/integrations/github/latest/docs/resources/organization_settings

  # (Required) The billing email address for the organization.
  billing_email = var.organization.billing_email

  # (Optional) The company name for the organization.
  company = var.organization.company

  # (Optional) The blog URL for the organization.
  blog = var.organization.blog

  # (Optional) The email address for the organization.
  email = var.organization.email

  # (Optional) The Twitter username for the organization.
  twitter_username = var.organization.twitter_username

  # (Optional) The location for the organization.
  location = var.organization.location

  # (Optional) The name for the organization.
  # var.common.github.orgから取得し、冗長な定義を排除する
  name = var.common.github.org

  # (Optional) The description for the organization.
  description = var.organization.description

  # (Optional) Whether organization projects are enabled.
  has_organization_projects = var.organization.has_organization_projects

  # (Optional) Whether repository projects are enabled.
  has_repository_projects = var.organization.has_repository_projects

  # (Optional) The default permission for organization members to create new repositories. Can be one of read, write, admin, or none. Defaults to read.
  # MAINTENANCE: "read"に制限。IN_ACTIVE_DEVELOPMENT: variableの値をそのまま使用。
  default_repository_permission = local.is_maintenance ? "read" : var.organization.default_repository_permission

  # (Optional) Whether members can create repositories. Defaults to true.
  # MAINTENANCE: false。IN_ACTIVE_DEVELOPMENT: variableの値をそのまま使用。
  members_can_create_repositories = local.is_maintenance ? false : var.organization.members_can_create_repositories

  # (Optional) Whether members can create public repositories. Defaults to true.
  members_can_create_public_repositories = false # 常にfalse（セキュリティ上の理由）

  # (Optional) Whether members can create private repositories. Defaults to true.
  # MAINTENANCE: false。IN_ACTIVE_DEVELOPMENT: variableの値をそのまま使用。
  members_can_create_private_repositories = local.is_maintenance ? false : var.organization.members_can_create_private_repositories

  # (Optional) Whether members can create internal repositories (Enterprise only).
  members_can_create_internal_repositories = var.organization.members_can_create_internal_repositories

  # (Optional) Whether members can create pages. Defaults to true.
  members_can_create_pages = var.organization.members_can_create_pages

  # (Optional) Whether members can create public pages. Defaults to true.
  members_can_create_public_pages = false # 常にfalse（セキュリティ上の理由）

  # (Optional) Whether members can create private pages. Defaults to true.
  members_can_create_private_pages = var.organization.members_can_create_private_pages

  # (Optional) Whether members can fork private repositories. Defaults to false.
  # MAINTENANCE: false（厳格）。IN_ACTIVE_DEVELOPMENT: variableの値をそのまま使用。
  members_can_fork_private_repositories = local.is_maintenance ? false : var.organization.members_can_fork_private_repositories

  # (Optional) Whether commit signatures are required. Defaults to false.
  # MAINTENANCE: true（厳格）。IN_ACTIVE_DEVELOPMENT: false（不要）。
  web_commit_signoff_required = local.is_maintenance ? true : var.organization.web_commit_signoff_required

  # (Optional) Whether advanced security is enabled for new repositories. Defaults to false.
  advanced_security_enabled_for_new_repositories = var.organization.advanced_security_enabled_for_new_repositories

  # (Optional) Whether Dependabot alerts are enabled for new repositories. Defaults to false.
  dependabot_alerts_enabled_for_new_repositories = var.organization.dependabot_alerts_enabled_for_new_repositories

  # (Optional) Whether Dependabot security updates are enabled for new repositories. Defaults to false.
  dependabot_security_updates_enabled_for_new_repositories = var.organization.dependabot_security_updates_enabled_for_new_repositories

  # (Optional) Whether dependency graph is enabled for new repositories. Defaults to false.
  dependency_graph_enabled_for_new_repositories = var.organization.dependency_graph_enabled_for_new_repositories

  # (Optional) Whether secret scanning is enabled for new repositories. Defaults to false.
  secret_scanning_enabled_for_new_repositories = var.organization.secret_scanning_enabled_for_new_repositories

  # (Optional) Whether secret scanning push protection is enabled for new repositories. Defaults to false.
  secret_scanning_push_protection_enabled_for_new_repositories = var.organization.secret_scanning_push_protection_enabled_for_new_repositories
}

# ============================================================================
# The following resources are commented out as there is no current use case.
# Uncomment and add corresponding variables as needed.
# 以下のリソースは現時点でユースケースがないためコメントアウト。
# 必要に応じてコメントを外し、対応するvariableを追加して使用してください。
# ============================================================================

# [Enterprise Organization]
# Retrieves information about a GitHub Enterprise instance and manages an Enterprise organization.
# GitHub Enterpriseインスタンスの情報を取得し、Enterprise配下の組織を作成・管理する。
# refs:
# - https://registry.terraform.io/providers/integrations/github/latest/docs/data-sources/enterprise
# - https://registry.terraform.io/providers/integrations/github/latest/docs/resources/enterprise_organization
# Purpose: Create and manage organizations within a GitHub Enterprise instance.
# 用途: GitHub Enterpriseインスタンス内で組織を作成・管理する場合に使用する。
# Commented out: Currently no plans to upgrade to GitHub Enterprise.
# コメントアウト理由: 現時点ではGitHub Enterpriseへのアップグレード予定がないため不要。
#
# data "github_enterprise" "this" {
#   slug = var.github_enterprise.slug
# }
#
# resource "github_enterprise_organization" "org" {
#   # refs: https://registry.terraform.io/providers/integrations/github/latest/docs/resources/enterprise_organization
#
#   # (Required) The ID of the enterprise.
#   enterprise_id = data.github_enterprise.this.id
#
#   # (Required) The name of the organization.
#   name = var.organization.name
#
#   # (Optional) The description of the organization.
#   description = var.organization.description
#
#   # (Optional) The display name of the organization.
#   display_name = var.organization.name
#
#   # (Required) The billing email address.
#   billing_email = var.organization.billing_email
#
#   # (Required) List of organization owner usernames.
#   admin_logins = [for admin in var.organization.members.memberships.admins : admin.username]
# }

# [Organization Block]
# Manages users that are blocked by the organization.
# 組織からブロックするユーザーを管理する。ブロックされたユーザーは組織のrepositoryにアクセスできなくなる。
# refs: https://registry.terraform.io/providers/integrations/github/latest/docs/resources/organization_block
# Purpose: Block abusive or unauthorized users from accessing organization resources.
# 用途: 不正アクセスや迷惑行為を行うユーザーを組織からブロックする場合に使用する。
# Commented out: No current need to block users via Terraform.
# コメントアウト理由: 現時点ではTerraformによるユーザーブロック管理の必要がないため不要。
#
# resource "github_organization_block" "this" {
#   # refs: https://registry.terraform.io/providers/integrations/github/latest/docs/resources/organization_block
#
#   # (Required) The name of the user to block.
#   username = "blocked-user"
# }

# [Organization Custom Properties]
# Manages organization-level custom properties for repositories.
# 組織レベルのカスタムプロパティを管理する。repositoryの分類・メタデータ管理に使用する。
# refs: https://registry.terraform.io/providers/integrations/github/latest/docs/resources/organization_custom_properties
# Purpose: Define custom metadata properties at the organization level for consistent repository classification.
# 用途: repositoryの分類・管理のために組織レベルでカスタムメタデータプロパティを定義する場合に使用する。
# Commented out: Custom properties are not yet defined at the organization level.
# コメントアウト理由: 現時点では組織レベルのカスタムプロパティ定義が不要。
#
# resource "github_organization_custom_properties" "this" {
#   # refs: https://registry.terraform.io/providers/integrations/github/latest/docs/resources/organization_custom_properties
#
#   # (Required) The name of the custom property.
#   property_name = "my-property"
#
#   # (Optional) The type of the custom property. Can be one of string, single_select, multi_select, or true_false. Defaults to string.
#   value_type = "string"
#
#   # (Optional) Whether the property is required for all repositories. Defaults to false.
#   required = false
#
#   # (Optional) The description of the custom property.
#   description = "A custom property"
#
#   # (Optional) The default value of the custom property.
#   default_value = null
#
#   # (Optional) List of allowed values for the custom property. Only applicable when value_type is single_select or multi_select.
#   allowed_values = []
#
#   # (Optional) Who can edit the property values. Can be org_actors (default, org owners only) or org_and_repo_actors (owners and repo admins).
#   values_editable_by = "org_actors"
# }
