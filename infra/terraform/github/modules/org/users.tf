# ============================================================================
# The following resources are commented out as there is no current use case.
# Uncomment and add corresponding variables as needed.
# 以下のリソースは現時点でユースケースがないためコメントアウト。
# 必要に応じてコメントを外し、対応するvariableを追加して使用してください。
# ============================================================================

# [User SSH Key]
# Manages SSH keys for the authenticated user.
# 認証ユーザーのSSH公開鍵を管理する。GitrepositoryへのSSHアクセスに使用。
# refs: https://registry.terraform.io/providers/integrations/github/latest/docs/resources/user_ssh_key
# Purpose: Add SSH public keys to the authenticated user's GitHub account for SSH-based repository access.
# 用途: SSH経由のrepositoryアクセスのためにGitHubアカウントにSSH公開鍵を追加する場合に使用する。
# Commented out: User SSH keys are not currently managed via Terraform.
# コメントアウト理由: 現時点ではユーザーのSSH鍵をTerraformで管理していないため不要。
#
# resource "github_user_ssh_key" "this" {
#   # refs: https://registry.terraform.io/providers/integrations/github/latest/docs/resources/user_ssh_key
#
#   # (Required) A descriptive name for the new key.
#   title = "Personal MacBook Air"
#
#   # (Required) The public SSH key to add to your GitHub account.
#   key = "ssh-rsa AAAA..."
# }

# [User GPG Key]
# Manages GPG keys for the authenticated user.
# 認証ユーザーのGPG公開鍵を管理する。コミット署名の検証に使用。
# refs: https://registry.terraform.io/providers/integrations/github/latest/docs/resources/user_gpg_key
# Purpose: Add GPG public keys to the authenticated user's GitHub account for commit signature verification.
# 用途: コミット署名の検証のためにGitHubアカウントにGPG公開鍵を追加する場合に使用する。
# Commented out: User GPG keys are not currently managed via Terraform.
# コメントアウト理由: 現時点ではユーザーのGPG鍵をTerraformで管理していないため不要。
#
# resource "github_user_gpg_key" "this" {
#   # refs: https://registry.terraform.io/providers/integrations/github/latest/docs/resources/user_gpg_key
#
#   # (Required) Your public GPG key, generated in ASCII-armored format.
#   armored_public_key = "-----BEGIN PGP PUBLIC KEY BLOCK-----\n...\n-----END PGP PUBLIC KEY BLOCK-----"
# }

# [User Invitation Accepter]
# Manages the acceptance of repository collaboration invitations for the authenticated user.
# 認証ユーザーのrepositoryコラボレーション招待の承認を管理する。招待を自動的に承認する。
# refs: https://registry.terraform.io/providers/integrations/github/latest/docs/resources/user_invitation_accepter
# Purpose: Automatically accept repository collaboration invitations for the authenticated user.
# 用途: 認証ユーザーのrepositoryコラボレーション招待を自動的に承認する場合に使用する。
# Commented out: Invitation acceptance is not currently automated via Terraform.
# コメントアウト理由: 現時点では招待の承認をTerraformで自動化していないため不要。
#
# resource "github_user_invitation_accepter" "this" {
#   # refs: https://registry.terraform.io/providers/integrations/github/latest/docs/resources/user_invitation_accepter
#
#   # (Optional) The ID of the invitation to accept. Required unless allow_empty_id is true.
#   invitation_id = 12345
#
#   # (Optional) Allow the ID to be unset. If true, the resource is bypassed when no ID is provided.
#   allow_empty_id = false
# }

# [Codespaces User Secret]
# Manages Codespaces secrets for the authenticated user.
# 認証ユーザーのCodespacesシークレットを管理する。ユーザー個人のCodespaces環境で使用する機密情報を管理。
# refs: https://registry.terraform.io/providers/integrations/github/latest/docs/resources/codespaces_user_secret
# Purpose: Configure personal Codespaces secrets for the authenticated user.
# 用途: 認証ユーザー個人のCodespaces環境で使用するシークレットを設定する場合に使用する。
# Commented out: User-level Codespaces secrets are not currently managed via Terraform.
# コメントアウト理由: 現時点ではユーザーレベルのCodespacesシークレットをTerraformで管理していないため不要。
#
# resource "github_codespaces_user_secret" "this" {
#   # refs: https://registry.terraform.io/providers/integrations/github/latest/docs/resources/codespaces_user_secret
#
#   # (Required) Name of the secret.
#   secret_name = "USER_CODESPACES_SECRET"
#
#   # (Optional) Encrypted value of the secret using the GitHub public key in Base64 format.
#   encrypted_value = null
#
#   # (Optional) Plaintext value of the secret to be encrypted.
#   # plaintext_value = null
#
#   # (Optional) An array of repository IDs that can access the user secret.
#   # selected_repository_ids = []
# }
