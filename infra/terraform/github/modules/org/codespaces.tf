# ============================================================================
# The following resources are commented out as there is no current use case.
# Uncomment and add corresponding variables as needed.
# 以下のリソースは現時点でユースケースがないためコメントアウト。
# 必要に応じてコメントを外し、対応するvariableを追加して使用してください。
# ============================================================================

# [Codespaces Organization Secret]
# Manages Codespaces secrets at the organization level.
# OrganizationレベルのCodespacesシークレットを管理する。Codespaces環境で使用する機密情報を一元管理。
# refs: https://registry.terraform.io/providers/integrations/github/latest/docs/resources/codespaces_organization_secret
# Purpose: Configure organization-wide Codespaces secrets for development environment access.
# 用途: Codespaces開発環境で使用するOrganization全体のシークレットを設定する場合に使用する。
# Commented out: Codespaces organization secrets are not currently managed via Terraform.
# コメントアウト理由: 現時点ではOrganizationレベルのCodespacesシークレットをTerraformで管理していないため不要。
#
# resource "github_codespaces_organization_secret" "this" {
#   # refs: https://registry.terraform.io/providers/integrations/github/latest/docs/resources/codespaces_organization_secret
#
#   # (Required) Name of the secret.
#   secret_name = "CODESPACES_SECRET"
#
#   # (Required) Configures the access that repositories have to the organization secret. Must be one of all, private, or selected.
#   visibility = "private"
#
#   # (Optional) Encrypted value of the secret using the GitHub public key in Base64 format.
#   encrypted_value = null
#
#   # (Optional) Plaintext value of the secret to be encrypted.
#   # plaintext_value = null
#
#   # (Optional) An array of repository IDs that can access the organization secret.
#   # selected_repository_ids = []
# }

# [Codespaces Organization Secret Repositories]
# Manages which repositories can access a Codespaces organization secret.
# CodespacesのOrganizationシークレットにアクセス可能なrepositoryを管理する。
# refs: https://registry.terraform.io/providers/integrations/github/latest/docs/resources/codespaces_organization_secret_repositories
# Purpose: Control which repositories can access organization-level Codespaces secrets.
# 用途: CodespacesのOrganizationシークレットへのrepositoryアクセスを管理する場合に使用する。
# Commented out: Codespaces organization secret repository access is not currently managed via Terraform.
# コメントアウト理由: 現時点ではCodespacesのOrganizationシークレットrepositoryアクセスをTerraformで管理していないため不要。
#
# resource "github_codespaces_organization_secret_repositories" "this" {
#   # refs: https://registry.terraform.io/providers/integrations/github/latest/docs/resources/codespaces_organization_secret_repositories
#
#   # (Required) Name of the existing secret.
#   secret_name = "CODESPACES_SECRET"
#
#   # (Required) An array of repository IDs that can access the organization secret.
#   selected_repository_ids = [12345]
# }
