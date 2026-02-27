# ============================================================================
# The following resources are commented out as there is no current use case.
# Uncomment and add corresponding variables as needed.
# 以下のリソースは現時点でユースケースがないためコメントアウト。
# 必要に応じてコメントを外し、対応するvariableを追加して使用してください。
# ============================================================================

# [Release]
# Manages releases for a GitHub repository.
# repositoryのリリースを管理する。バージョンタグに基づくリリースノートの作成・公開に使用。
# refs: https://registry.terraform.io/providers/integrations/github/latest/docs/resources/release
# Purpose: Create and manage releases with tag-based versioning and release notes.
# 用途: タグベースのバージョニングとリリースノートを使用してリリースを作成・管理する場合に使用する。
# Commented out: Releases are not currently managed via Terraform.
# コメントアウト理由: 現時点ではリリースをTerraformで管理していないため不要。
#
# resource "github_release" "this" {
#   # refs: https://registry.terraform.io/providers/integrations/github/latest/docs/resources/release
#
#   # (Required) The name of the repository.
#   repository = github_repository.this.name
#
#   # (Required) The name of the tag.
#   tag_name = "v1.0.0"
#
#   # (Optional) The branch name or commit SHA to create the tag from. Defaults to the default branch.
#   target_commitish = null
#
#   # (Optional) The name of the release.
#   name = "v1.0.0"
#
#   # (Optional) Text describing the contents of the tag.
#   body = "Release notes for v1.0.0"
#
#   # (Optional) Set to false to create a published release. Defaults to true (draft).
#   draft = false
#
#   # (Optional) Set to true to identify the release as a prerelease.
#   prerelease = false
#
#   # (Optional) Set to true to automatically generate the name and body for this release.
#   generate_release_notes = false
#
#   # (Optional) If specified, a discussion of the specified category is created and linked to the release.
#   discussion_category_name = null
# }
