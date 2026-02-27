# ============================================================================
# The following resources are commented out as there is no current use case.
# Uncomment and add corresponding variables as needed.
# 以下のリソースは現時点でユースケースがないためコメントアウト。
# 必要に応じてコメントを外し、対応するvariableを追加して使用してください。
# ============================================================================

# [Dependabot Organization Secret]
# Manages Dependabot secrets at the organization level.
# OrganizationレベルのDependabotシークレットを管理する。プライベートレジストリへのアクセス等に使用。
# refs: https://registry.terraform.io/providers/integrations/github/latest/docs/resources/dependabot_organization_secret
# Purpose: Configure organization-wide Dependabot secrets for private registry access or authentication.
# 用途: プライベートレジストリへのアクセスや認証のためにOrganization全体のDependabotシークレットを設定する場合に使用する。
# Commented out: Dependabot organization secrets are not currently managed via Terraform.
# コメントアウト理由: 現時点ではOrganizationレベルのDependabotシークレットをTerraformで管理していないため不要。
#
# resource "github_dependabot_organization_secret" "this" {
#   # refs: https://registry.terraform.io/providers/integrations/github/latest/docs/resources/dependabot_organization_secret
#
#   # (Required) Name of the secret.
#   secret_name = "DEPENDABOT_SECRET"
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
#   # (Optional) ID of the public key used to encrypt the secret.
#   # key_id = null
#
#   # (Optional) An array of repository IDs that can access the organization secret. Requires visibility to be set to selected.
#   # selected_repository_ids = []
# }

# [Dependabot Organization Secret Repositories]
# Manages which repositories can access a Dependabot organization secret (bulk assignment).
# DependabotのOrganizationシークレットにアクセス可能なrepositoryを一括管理する。
# refs: https://registry.terraform.io/providers/integrations/github/latest/docs/resources/dependabot_organization_secret_repositories
# Purpose: Control which repositories can access organization-level Dependabot secrets in bulk.
# 用途: DependabotのOrganizationシークレットへのrepositoryアクセスを一括管理する場合に使用する。
# Commented out: Dependabot organization secret repository access is not currently managed via Terraform.
# コメントアウト理由: 現時点ではDependabotのOrganizationシークレットrepositoryアクセスをTerraformで管理していないため不要。
#
# resource "github_dependabot_organization_secret_repositories" "this" {
#   # refs: https://registry.terraform.io/providers/integrations/github/latest/docs/resources/dependabot_organization_secret_repositories
#
#   # (Required) Name of the Dependabot organization secret.
#   secret_name = "DEPENDABOT_SECRET"
#
#   # (Required) List of IDs for the repositories that should be able to access the secret.
#   selected_repository_ids = [12345]
# }

# [Dependabot Organization Secret Repository (Singular)]
# Manages a single repository's access to a Dependabot organization secret.
# 個別のrepositoryに対してDependabotのOrganizationシークレットへのアクセスを付与する。
# refs: https://registry.terraform.io/providers/integrations/github/latest/docs/resources/dependabot_organization_secret_repository
# Purpose: Grant a single repository access to a Dependabot organization secret when visibility is set to selected.
# 用途: visibility=selectedのDependabotシークレットに対して個別repositoryのアクセスを管理する場合に使用する。
# Commented out: Dependabot organization secret repository access is not currently managed via Terraform.
# コメントアウト理由: 現時点ではDependabotのOrganizationシークレットrepositoryアクセスをTerraformで管理していないため不要。
#
# resource "github_dependabot_organization_secret_repository" "this" {
#   # refs: https://registry.terraform.io/providers/integrations/github/latest/docs/resources/dependabot_organization_secret_repository
#
#   # (Required) Name of the Dependabot organization secret.
#   secret_name = "DEPENDABOT_SECRET"
#
#   # (Required) ID of the repository that should be able to access the secret.
#   repository_id = 12345
# }
