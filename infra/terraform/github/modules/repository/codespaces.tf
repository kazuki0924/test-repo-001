# ============================================================================
# The following resources are commented out as there is no current use case.
# Uncomment and add corresponding variables as needed.
# 以下のリソースは現時点でユースケースがないためコメントアウト。
# 必要に応じてコメントを外し、対応するvariableを追加して使用してください。
# ============================================================================

# [Codespaces Secret]
# Manages Codespaces secrets for a GitHub repository.
# repositoryレベルのCodespacesシークレットを管理する。Codespaces環境で使用する機密情報を管理。
# refs: https://registry.terraform.io/providers/integrations/github/latest/docs/resources/codespaces_secret
# Purpose: Configure repository-level Codespaces secrets for development environment access.
# 用途: Codespaces開発環境で使用するrepositoryレベルのシークレットを設定する場合に使用する。
# Commented out: Codespaces secrets are not currently managed via Terraform at the repository level.
# コメントアウト理由: 現時点ではrepositoryレベルのCodespacesシークレットをTerraformで管理していないため不要。
#
# resource "github_codespaces_secret" "this" {
#   # refs: https://registry.terraform.io/providers/integrations/github/latest/docs/resources/codespaces_secret
#
#   # (Required) Name of the repository.
#   repository = github_repository.this.name
#
#   # (Required) Name of the secret.
#   secret_name = "CODESPACES_SECRET"
#
#   # (Optional) Encrypted value of the secret using the GitHub public key in Base64 format.
#   encrypted_value = null
#
#   # (Optional) Plaintext value of the secret to be encrypted.
#   # plaintext_value = null
# }
