# ============================================================================
# The following resources are commented out as there is no current use case.
# Uncomment and add corresponding variables as needed.
# 以下のリソースは現時点でユースケースがないためコメントアウト。
# 必要に応じてコメントを外し、対応するvariableを追加して使用してください。
# ============================================================================

# [Dependabot Secret]
# Manages Dependabot secrets for a GitHub repository.
# repositoryレベルのDependabotシークレットを管理する。プライベートレジストリへのアクセス等に使用。
# refs: https://registry.terraform.io/providers/integrations/github/latest/docs/resources/dependabot_secret
# Purpose: Configure repository-level Dependabot secrets for private registry access or authentication.
# 用途: プライベートレジストリへのアクセスや認証のためにrepositoryレベルのDependabotシークレットを設定する場合に使用する。
# Commented out: Dependabot secrets are not currently managed via Terraform at the repository level.
# コメントアウト理由: 現時点ではrepositoryレベルのDependabotシークレットをTerraformで管理していないため不要。
#
# resource "github_dependabot_secret" "this" {
#   # refs: https://registry.terraform.io/providers/integrations/github/latest/docs/resources/dependabot_secret
#
#   # (Required) Name of the repository.
#   repository = github_repository.this.name
#
#   # (Required) Name of the secret.
#   secret_name = "DEPENDABOT_SECRET"
#
#   # (Optional) ID of the public key used to encrypt the secret.
#   # key_id = null
#
#   # (Optional) Encrypted value of the secret using the GitHub public key in Base64 format.
#   encrypted_value = null
#
#   # (Optional) Plaintext value of the secret to be encrypted.
#   # plaintext_value = null
# }
