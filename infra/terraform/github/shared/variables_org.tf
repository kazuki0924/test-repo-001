# Module-specific variable definitions for the "org" module
# orgモジュール固有のvariable定義
#
# This file is automatically symlinked to the org infra module and its root module
# when running terragrunt commands (e.g., `terragrunt run plan --all`).
# Changes to this file are reflected in the org module only. Do not manually copy — symlinks
# are created by terragrunt hooks in root.hcl.
#
# Note: This file is NOT symlinked to resource modules (modules/resource/*/).
# Variables needed by resource modules must be defined in variables_github.tf instead.
#
# 当ファイルはterragruntコマンド実行時(e.g. `terragrunt run plan --all`)にorgのinfra moduleと
# root moduleにsymbolic linkが自動作成されるため、手動でコピーして用意する必要はありません。
# オリジナルのファイルの変更がorg moduleに自動的に反映されます。
#
# 注意: 当ファイルはresource module(modules/resource/*/)にはsymlinkされません。
# resource moduleで使用する変数はvariables_github.tfに定義してください。

variable "organization" {
  description = "GitHub Organization"
  sensitive   = false
  nullable    = false

  type = object({
    # (Deprecated) Organization name is now derived from var.common.github.org.
    # This field is kept for backward compatibility but is NOT used in github_organization_settings.name.
    # Organization名はvar.common.github.orgから取得するため、このフィールドは使用されない。
    name = optional(string, "my-org")
    # (Optional) Description of the organization.
    description = optional(string, "description of my org")
    # (Required) Billing email address.
    billing_email = optional(string, "billing@my-org.example.com")
    # (Optional) Company name.
    company = optional(string, "My Company Inc.")
    # (Optional) Blog URL.
    blog = optional(string, "https://engineering.my-org.example.com")
    # (Optional) Email address.
    email = optional(string, "contact@my-org.example.com")
    # (Optional) Twitter username.
    twitter_username = optional(string, "")
    # (Optional) Location.
    location = optional(string, "Tokyo, Japan")
    # (Optional) Whether organization projects are enabled.
    has_organization_projects = optional(bool, true)
    # (Optional) Whether repository projects are enabled.
    has_repository_projects = optional(bool, true)
    # (Optional) The default permission for organization members. Can be one of read, write, admin, or none.
    # 組織メンバーのデフォルト権限。read, write, admin, noneのいずれかを指定。
    default_repository_permission = optional(string, "read")
    # (Optional) Whether members can create repositories.
    members_can_create_repositories = optional(bool, true)
    # (Optional) Whether members can create public repositories.
    members_can_create_public_repositories = optional(bool, false)
    # (Optional) Whether members can create private repositories.
    members_can_create_private_repositories = optional(bool, true)
    # (Optional) Whether members can create internal repositories (Enterprise only).
    members_can_create_internal_repositories = optional(bool, false)
    # (Optional) Whether members can create pages.
    members_can_create_pages = optional(bool, true)
    # (Optional) Whether members can create public pages.
    members_can_create_public_pages = optional(bool, false)
    # (Optional) Whether members can create private pages.
    members_can_create_private_pages = optional(bool, true)
    # (Optional) Whether members can fork private repositories.
    members_can_fork_private_repositories = optional(bool, true) # It's reccommended to disable for better control over code sharing and security, but it depends on your organization's needs and policies.
    # (Optional) Whether commit signatures are required for web-based commits.
    web_commit_signoff_required = optional(bool, false)
    # (Optional) Whether advanced security is enabled for new repositories.
    advanced_security_enabled_for_new_repositories = optional(bool, false) # It's a paid feature that provides features like code scanning and secret scanning. Enabling it for new repositories can enhance security.
    # (Optional) Whether Dependabot alerts are enabled for new repositories.
    dependabot_alerts_enabled_for_new_repositories = optional(bool, true)
    # (Optional) Whether Dependabot security updates are enabled for new repositories.
    dependabot_security_updates_enabled_for_new_repositories = optional(bool, true)
    # (Optional) Whether dependency graph is enabled for new repositories.
    dependency_graph_enabled_for_new_repositories = optional(bool, true)
    # (Optional) Whether secret scanning is enabled for new repositories.
    # NOTE: Requires GitHub Advanced Security license for private repositories.
    secret_scanning_enabled_for_new_repositories = optional(bool, false)
    # (Optional) Whether secret scanning push protection is enabled for new repositories.
    # NOTE: Requires GitHub Advanced Security license for private repositories.
    secret_scanning_push_protection_enabled_for_new_repositories = optional(bool, false)
    members = optional(object({
      memberships = optional(object({
        members = optional(map(object({
          # (Required) GitHub username.
          username = optional(string, "username")
        })), {})
        admins = optional(map(object({
          # (Required) GitHub username.
          username = optional(string, "username")
        })), {})
      }), {})
    }), {})
  })

  validation {
    condition     = contains(["read", "write", "admin", "none"], var.organization.default_repository_permission)
    error_message = "organization.default_repository_permissionは次のいずれかを指定してください: read, write, admin, none"
  }

  default = {
    name = "my-org"
  }
}

variable "github_enterprise" {
  description = "GitHub Enterprise"
  sensitive   = false
  nullable    = false

  type = object({
    # (Required) Slug of the enterprise.
    slug = optional(string, "my-enterprise")
  })

  default = {
    slug = "my-enterprise"
  }
}

variable "teams" {
  description = "GitHub Teams"
  sensitive   = false
  nullable    = false

  type = list(object({
    # (Required) Name of the team.
    name = optional(string, "my-team")
    # (Optional) Description of the team.
    description = optional(string, "team's description")
    # (Optional) Privacy level. Valid values: secret, closed.
    privacy = optional(string, "closed")
    members = optional(list(object({
      # (Required) GitHub username.
      username = optional(string, "username")
      # (Optional) Role in the team. Valid values: member, maintainer.
      role = optional(string, "member")
      })), [
      {
        username = "username"
        role     = "member"
      }
    ])
  }))

  default = [
    {
      name    = "my-team"
      privacy = "closed"
    }
  ]
}

# Organization全体で共有するGitHub Actions変数・シークレットの設定
# - Organization Variablesは複数repositoryで共通の非シークレットな値を管理する
# - Organization Secretsは複数repositoryで共通のシークレットを管理する
# - visibility設定でアクセス範囲を制御(all: 全repository, private: プライベートrepository, selected: 選択したrepository)
# - visibility = "selected" の場合、selected_repository_idsでアクセス可能なrepositoryを指定する
variable "org_github_actions" {
  description = "GitHub Actions Organization Settings"
  sensitive   = false
  nullable    = false

  type = object({
    # Organization-level Actions variables
    # map key = variable name, value = { value, visibility }
    # Note: GITHUB_ prefixed names are not allowed by the GitHub API
    # GITHUB_ がprefixの名前はGitHub APIでエラーとなる
    variables = optional(map(object({
      # (Required) Value of the variable.
      value = optional(string, "")
      # (Required) Visibility. Must be one of: all, private, selected.
      visibility = optional(string, "private")
    })), {})
    # Organization-level Actions secret configurations (keys and visibility only)
    # Actual secret values are provided separately via org_github_actions_secrets
    # シークレットの実値は別途org_github_actions_secretsで指定する
    secrets = optional(map(object({
      # (Required) Visibility. Must be one of: all, private, selected.
      visibility = optional(string, "private")
    })), {})
    # Repository IDs for visibility = "selected" secrets/variables
    # visibility = "selected" のシークレット・変数で共通利用するrepositoryIDの一覧
    selected_repository_ids = optional(list(number), [])
  })

  validation {
    condition = alltrue([
      for name, config in var.org_github_actions.variables : contains([
        "all", "private", "selected",
      ], config.visibility)
    ])
    error_message = "org_github_actions.variables[*].visibilityは次のいずれかを指定してください: all, private, selected"
  }

  validation {
    condition = alltrue([
      for name, config in var.org_github_actions.secrets : contains([
        "all", "private", "selected",
      ], config.visibility)
    ])
    error_message = "org_github_actions.secrets[*].visibilityは次のいずれかを指定してください: all, private, selected"
  }

  default = {}
}

variable "org_github_actions_secrets" {
  description = "GitHub Actions Organization Secrets (plaintext values)"
  sensitive   = true
  nullable    = false

  # map key = secret name (must match keys in org_github_actions.secrets)
  # map value = plaintext secret value (encrypted by the provider)
  type = map(string)

  default = {}
}

# OrganizationのGITHUB_TOKENデフォルト権限とPR承認設定
# refs: https://registry.terraform.io/providers/integrations/github/latest/docs/resources/actions_organization_workflow_permissions
variable "org_workflow_permissions" {
  description = "GitHub Actions Organization Workflow Permissions"
  sensitive   = false
  nullable    = false

  type = object({
    # (Optional) The default workflow permissions granted to the GITHUB_TOKEN. Can be read or write. Defaults to read.
    # GITHUB_TOKENに付与するデフォルト権限。readまたはwriteを指定。
    default_workflow_permissions = optional(string, "read")
    # (Optional) Whether GitHub Actions can approve pull request reviews. Defaults to false.
    # GitHub ActionsによるPR承認の可否。
    can_approve_pull_request_reviews = optional(bool, false)
  })

  validation {
    condition     = contains(["read", "write"], var.org_workflow_permissions.default_workflow_permissions)
    error_message = "org_workflow_permissions.default_workflow_permissionsは次のいずれかを指定してください: read, write"
  }

  default = {
    default_workflow_permissions     = "read"
    can_approve_pull_request_reviews = false
  }
}

# Organization全体に適用するルールセット設定
# refs:
# - https://docs.github.com/en/enterprise-cloud@latest/repositories/configuring-branches-and-merges-in-your-repository/managing-rulesets/about-rulesets
# - https://registry.terraform.io/providers/integrations/github/latest/docs/resources/organization_ruleset
variable "org_rulesets" {
  description = "GitHub Organization Rulesets"
  sensitive   = false
  nullable    = false

  type = object({
    # ブランチ命名規則
    branch_name_patterns = optional(object({
      enabled  = optional(bool, false)
      name     = optional(string, "branch-name-patterns-git-feature-flow")
      operator = optional(string, "regex")
      pattern  = optional(string, "^(build/|chore/|ci/|docs/|feat/|fix/|perf/|refactor/|revert/|style/|test/)\\w[\\w-]+$")
    }), {})
    # セマンティックバージョニングのタグ命名規則
    # refs:
    # - https://semver.org/
    # - https://github.com/googleapis/release-please
    semver_tag_patterns = optional(object({
      enabled  = optional(bool, false)
      name     = optional(string, "semver-tags")
      operator = optional(string, "regex")
      pattern  = optional(string, "^v(0|[1-9]\\d*)\\.(0|[1-9]\\d*)\\.(0|[1-9]\\d*)$")
    }), {})
    # Conventional Commitsフォーマットの強制
    # refs: https://www.conventionalcommits.org/en/v1.0.0/
    conventional_commits = optional(object({
      enabled  = optional(bool, false)
      name     = optional(string, "conventionalcommit")
      operator = optional(string, "regex")
      # refs: https://gist.github.com/donhector/9b4139f1db682a77c9cdd3110e259505#file-conventional-commit-regex-md
      pattern = optional(string, "^(build|chore|ci|docs|feat|fix|perf|refactor|revert|style|test)(\\(\\w+((,|\\/|\\\\)?\\s?\\w+)+\\))?!?: [\\S ]{1,99}[^\\.]$")
    }), {})
  })

  default = {
    branch_name_patterns = {
      enabled = false
    }
    semver_tag_patterns = {
      enabled = false
    }
    conventional_commits = {
      enabled = false
    }
  }
}

variable "is_org_import" {
  description = "既存のOrganizationリソースをimportするかどうかを決めるフラグ"
  # NOTE: 新規作成はterraform testや実機での動作確認等の目的で行う
  sensitive = false
  nullable  = false

  type = bool

  default = true
}
