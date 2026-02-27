# [Organization Membership]

# Manages organization membership for regular members.
# 組織の一般メンバーを管理する。memberロールでrepositoryへのアクセス権限を付与。

resource "github_membership" "member" {
  # refs: https://registry.terraform.io/providers/integrations/github/latest/docs/resources/membership
  for_each = var.organization.members.memberships.members

  # (Required) The user to add to the organization.
  username = each.value.username

  # (Optional) The role of the user within the organization. Must be one of member or admin. Defaults to member.
  role = "member"

  # (Optional) Defaults to false. If set to true, when this resource is destroyed, the member will not be removed from the organization. Instead, the member's role will be downgraded to member.
  downgrade_on_destroy = false
}

# Manages organization membership for admin users (owners).
# 組織の管理者(owner)を管理する。adminロールで組織全体の設定変更権限を付与。

resource "github_membership" "admin" {
  # refs: https://registry.terraform.io/providers/integrations/github/latest/docs/resources/membership
  for_each = var.organization.members.memberships.admins

  # (Required) The user to add to the organization.
  username = each.value.username

  # (Optional) The role of the user within the organization. Must be one of member or admin. Defaults to member. The admin designation corresponds to the "owner" role in the GitHub UI.
  role = "admin"

  # (Optional) Defaults to false. If set to true, when this resource is destroyed, the member will not be removed from the organization. Instead, the member's role will be downgraded to member.
  downgrade_on_destroy = false
}

# ============================================================================
# The following resources are commented out as there is no current use case.
# Uncomment and add corresponding variables as needed.
# 以下のリソースは現時点でユースケースがないためコメントアウト。
# 必要に応じてコメントを外し、対応するvariableを追加して使用してください。
# ============================================================================

# [Organization Invitation]
# Manages organization invitations for external collaborators.
# 組織への招待を管理する。外部コラボレーターや新規メンバーへの招待メール送信を自動化する。
# refs: https://registry.terraform.io/providers/integrations/github/latest/docs/resources/organization_invitation
# Purpose: Automate the invitation process for new members or external collaborators.
# 用途: 新規メンバーや外部コラボレーターへの組織招待を自動化する場合に使用する。
# Commented out: Member management is done directly via github_membership which handles existing users.
# コメントアウト理由: 現時点ではgithub_membershipで既存ユーザーの管理を行っているため、招待リソースは不要。
#
# resource "github_organization_invitation" "this" {
#   # refs: https://registry.terraform.io/providers/integrations/github/latest/docs/resources/organization_invitation
#
#   # (Required) The email address of the user to invite.
#   email = "user@example.com"
#
#   # (Optional) The role of the user within the organization. Must be one of member or admin.
#   role = "member"
# }
