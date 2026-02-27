# ============================================================================
# The following resources are commented out as there is no current use case.
# Uncomment and add corresponding variables as needed.
# 以下のリソースは現時点でユースケースがないためコメントアウト。
# 必要に応じてコメントを外し、対応するvariableを追加して使用してください。
# ============================================================================

# [Organization Repository Role]
# Manages custom organization repository roles. Replacement for github_organization_custom_role.
# 組織のカスタムrepositoryロールを管理する。github_organization_custom_roleの後継リソース。Enterprise Cloudのみ利用可能。
# refs: https://registry.terraform.io/providers/integrations/github/latest/docs/resources/organization_repository_role
# Purpose: Define custom repository roles with specific permissions for fine-grained access control.
# 用途: 詳細なアクセス制御のためにカスタムrepositoryロールを定義する場合に使用する。
# Commented out: Custom repository roles are not currently defined. Enterprise Cloud only.
# コメントアウト理由: 現時点ではカスタムrepositoryロールを定義していないため不要。Enterprise Cloudのみ。
#
# resource "github_organization_repository_role" "this" {
#   # refs: https://registry.terraform.io/providers/integrations/github/latest/docs/resources/organization_repository_role
#
#   # (Required) The name of the organization repository role.
#   name = "custom-repo-role"
#
#   # (Optional) The description of the organization repository role.
#   description = "A custom repository role"
#
#   # (Required) The system role from which this role inherits permissions.
#   base_role = "read"
#
#   # (Required) The permissions included in this role.
#   permissions = ["reopen_issue"]
# }

# [Organization Role]
# Manages organization-level roles (not repository roles).
# 組織レベルのロールを管理する。repositoryロールとは異なり、組織全体の権限を設定する。Enterprise Cloudのみ利用可能。
# refs: https://registry.terraform.io/providers/integrations/github/latest/docs/resources/organization_role
# Purpose: Define organization-level roles with specific permissions for managing the organization.
# 用途: 組織管理のための組織レベルロールを定義する場合に使用する。
# Commented out: Organization-level roles are not currently defined. Enterprise Cloud only.
# コメントアウト理由: 現時点では組織レベルのロールを定義していないため不要。Enterprise Cloudのみ。
#
# resource "github_organization_role" "this" {
#   # refs: https://registry.terraform.io/providers/integrations/github/latest/docs/resources/organization_role
#
#   # (Required) The name of the organization role.
#   name = "custom-org-role"
#
#   # (Optional) The description of the organization role.
#   description = "A custom organization role"
#
#   # (Optional) The system role from which this role inherits permissions. Can be one of none, read, triage, write, maintain, or admin. Defaults to none.
#   base_role = "none"
#
#   # (Required) The permissions included in this role. Only organization permissions can be set if base_role is not set or is none.
#   permissions = ["manage_organization_actions_settings"]
# }

# [Organization Role Team]
# Assigns an organization role to a team.
# チームに組織ロールを割り当てる。チーム単位での権限管理を可能にする。
# refs: https://registry.terraform.io/providers/integrations/github/latest/docs/resources/organization_role_team
# Purpose: Assign organization roles to teams for team-based access control.
# 用途: チームベースのアクセス制御のために組織ロールをチームに割り当てる場合に使用する。
# Commented out: Organization role assignments to teams are not currently configured.
# コメントアウト理由: 現時点では組織ロールのチームへの割り当てを構成していないため不要。
#
# resource "github_organization_role_team" "this" {
#   # refs: https://registry.terraform.io/providers/integrations/github/latest/docs/resources/organization_role_team
#
#   # (Required) The ID of the organization role.
#   role_id = 12345
#
#   # (Required) The slug of the team name.
#   team_slug = "my-team"
# }

# [Organization Role User]
# Assigns an organization role to a user.
# ユーザーに組織ロールを割り当てる。個別ユーザーへの権限付与に使用。
# refs: https://registry.terraform.io/providers/integrations/github/latest/docs/resources/organization_role_user
# Purpose: Assign organization roles to individual users for user-based access control.
# 用途: ユーザーベースのアクセス制御のために組織ロールを個別ユーザーに割り当てる場合に使用する。
# Commented out: Organization role assignments to users are not currently configured.
# コメントアウト理由: 現時点では組織ロールのユーザーへの割り当てを構成していないため不要。
#
# resource "github_organization_role_user" "this" {
#   # refs: https://registry.terraform.io/providers/integrations/github/latest/docs/resources/organization_role_user
#
#   # (Required) The ID of the organization role.
#   role_id = 12345
#
#   # (Required) The login for the GitHub user account.
#   login = "some-user"
# }
