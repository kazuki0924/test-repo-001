# [Team]

# Manages GitHub teams with privacy and description settings.
# GitHubチームを作成・管理する。メンバーシップ・プライバシー設定をvar.teamsの定義に基づいて一元管理。

resource "github_team" "this" {
  # refs: https://registry.terraform.io/providers/integrations/github/latest/docs/resources/team
  for_each = { for team in var.teams : team.name => team }

  # (Required) The name of the team.
  name = each.value.name

  # (Optional) A description of the team.
  description = each.value.description

  # (Optional) The level of privacy for the team. Must be one of secret (default) or closed.
  privacy = each.value.privacy
}

# Manages the members of GitHub teams.
# チームメンバーの追加・ロール設定を管理する。maintainerとmemberの2種類のロールを割り当て可能。

resource "github_team_members" "this" {
  # refs: https://registry.terraform.io/providers/integrations/github/latest/docs/resources/team_members
  depends_on = [github_team.this]
  for_each   = { for team in var.teams : team.name => team }

  # (Required) The team id or the team slug.
  team_id = github_team.this[each.key].id

  # (Required) List of team members block.
  dynamic "members" {
    for_each = each.value.members

    content {
      # (Required) The user to add to the team.
      username = members.value.username
      # (Optional) The role of the user within the team. Must be one of member or maintainer. Defaults to member.
      role = members.value.role
    }
  }
}

# ============================================================================
# The following resources are commented out as there is no current use case.
# Uncomment and add corresponding variables as needed.
# 以下のリソースは現時点でユースケースがないためコメントアウト。
# 必要に応じてコメントを外し、対応するvariableを追加して使用してください。
# ============================================================================

# [Team Membership (Singular)]
# Manages individual team membership for a GitHub team.
# 個別のチームメンバーシップを管理する。github_team_membersとは異なり1ユーザーずつ管理する。
# refs: https://registry.terraform.io/providers/integrations/github/latest/docs/resources/team_membership
# Purpose: Add or remove a single user from a team with a specific role.
# 用途: 特定のユーザーを個別にチームに追加・削除する場合に使用する。
# Commented out: Team members are managed in bulk via github_team_members.
# コメントアウト理由: チームメンバーはgithub_team_membersで一括管理しているため不要。
#
# resource "github_team_membership" "this" {
#   # refs: https://registry.terraform.io/providers/integrations/github/latest/docs/resources/team_membership
#
#   # (Required) The GitHub team id or the GitHub team slug.
#   team_id = github_team.this["my-team"].id
#
#   # (Required) The user to add to the team.
#   username = "some-user"
#
#   # (Optional) The role of the user within the team. Must be one of member or maintainer. Defaults to member.
#   role = "member"
# }

# [Team Repository]
# Manages a team's access to a GitHub repository.
# チームのrepositoryへのアクセス権限を設定する。pull、push、maintain、admin等の権限レベルを指定。
# refs: https://registry.terraform.io/providers/integrations/github/latest/docs/resources/team_repository
# Purpose: Grant a team access to a specific repository with a given permission level.
# 用途: チームに対して特定のrepositoryへのアクセス権限を付与する場合に使用する。
# Commented out: Repository-level team access is managed in the repository module via github_repository_collaborators.
# コメントアウト理由: repositoryレベルのチームアクセスはrepositoryモジュールのgithub_repository_collaboratorsで管理しているため不要。
#
# resource "github_team_repository" "this" {
#   # refs: https://registry.terraform.io/providers/integrations/github/latest/docs/resources/team_repository
#
#   # (Required) The GitHub team id or the GitHub team slug.
#   team_id = github_team.this["my-team"].id
#
#   # (Required) The repository to add to the team.
#   repository = "my-repo"
#
#   # (Optional) The permissions of team members regarding the repository. Must be one of pull, triage, push, maintain, admin or the name of an existing custom repository role. Defaults to pull.
#   permission = "pull"
# }

# [Team Settings (Code Review Delegation)]
# Manages code review delegation settings for a GitHub team.
# コードレビューの委任設定を管理する。ラウンドロビン等のアルゴリズムでレビュアーを自動割り当て。
# refs: https://registry.terraform.io/providers/integrations/github/latest/docs/resources/team_settings
# Purpose: Configure automatic pull request review assignment for team members.
# 用途: チームメンバーへのプルリクエストレビューの自動割り当てを設定する場合に使用する。
# Commented out: Code review delegation is not currently configured via Terraform.
# コメントアウト理由: 現時点ではコードレビュー委任設定をTerraformで管理していないため不要。
#
# resource "github_team_settings" "this" {
#   # refs: https://registry.terraform.io/providers/integrations/github/latest/docs/resources/team_settings
#
#   # (Required) The GitHub team id or the GitHub team slug.
#   team_id = github_team.this["my-team"].id
#
#   # (Optional) Configures code review delegation settings for the team.
#   review_request_delegation {
#     # (Optional) The algorithm to use when assigning pull requests to team members. Accepts ROUND_ROBIN or LOAD_BALANCE. Defaults to ROUND_ROBIN.
#     algorithm = "ROUND_ROBIN"
#     # (Optional) Number of team members to assign per pull request.
#     member_count = 1
#     # (Optional) Whether to notify the entire team when at least one member is also assigned to the pull request.
#     notify = true
#   }
# }

# [Organization Security Manager]
# Manages the security manager role for a GitHub team.
# チームにセキュリティマネージャーロールを付与する。セキュリティアラートや脆弱性情報へのアクセスを許可。
# refs: https://registry.terraform.io/providers/integrations/github/latest/docs/resources/organization_security_manager
# Purpose: Assign the security manager role to a team for access to security alerts and vulnerability information.
# 用途: セキュリティアラートや脆弱性情報へのアクセスのためにチームにセキュリティマネージャーロールを付与する場合に使用する。
# Commented out: Security manager role assignment is not currently configured via Terraform.
# コメントアウト理由: 現時点ではセキュリティマネージャーロールの割り当てをTerraformで管理していないため不要。
#
# resource "github_organization_security_manager" "this" {
#   # refs: https://registry.terraform.io/providers/integrations/github/latest/docs/resources/organization_security_manager
#
#   # (Required) The slug of the team to manage.
#   team_slug = github_team.this["my-team"].slug
# }

# [Team Sync Group Mapping]
# Manages the mapping between a GitHub team and an identity provider (IdP) group.
# GitHubチームとIdPグループ(Azure AD、Okta等)の同期マッピングを管理する。IdP連携によるチームメンバーの自動同期に使用。
# refs: https://registry.terraform.io/providers/integrations/github/latest/docs/resources/team_sync_group_mapping
# Purpose: Synchronize team membership with an external identity provider for automated user provisioning.
# 用途: 外部IdPとチームメンバーシップを同期し、ユーザープロビジョニングを自動化する場合に使用する。
# Commented out: IdP group synchronization is not currently configured.
# コメントアウト理由: 現時点ではIdPグループ同期を構成していないため不要。
#
# resource "github_team_sync_group_mapping" "this" {
#   # refs: https://registry.terraform.io/providers/integrations/github/latest/docs/resources/team_sync_group_mapping
#
#   # (Required) Slug of the team.
#   team_slug = "some-team"
#
#   # (Required) An Array of GitHub Identity Provider Groups (or empty []).
#   group {
#     # (Required) The ID of the IdP group.
#     group_id = "12345678"
#
#     # (Required) The name of the IdP group.
#     group_name = "some-idp-group"
#
#     # (Required) The description of the IdP group.
#     group_description = "Some IdP Group"
#   }
# }
