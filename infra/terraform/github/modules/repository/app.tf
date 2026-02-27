# [App Installation]

# Manages GitHub App installation repository selection.
# GitHub Appのインストール対象repositoryを管理する。CI環境以外かつオーナー権限がある場合のみ設定可能。

resource "github_app_installation_repositories" "this" {
  # refs: https://registry.terraform.io/providers/integrations/github/latest/docs/resources/app_installation_repositories
  for_each = {
    for app in var.github_apps : app.name => app
    if lower(var.is_ci) != "true" && var.is_owner == true
  }

  # (Required) The GitHub app installation id.
  installation_id = each.value.installation_id

  # (Required) A list of repository names to install the app on.
  selected_repositories = [github_repository.this.name]
}

# ============================================================================
# The following resources are commented out as there is no current use case.
# Uncomment and add corresponding variables as needed.
# 以下のリソースは現時点でユースケースがないためコメントアウト。
# 必要に応じてコメントを外し、対応するvariableを追加して使用してください。
# ============================================================================

# [App Installation Repository (Singular)]
# Manages a single repository for a GitHub App installation.
# GitHub Appのインストール対象repositoryを個別管理する。github_app_installation_repositoriesとは異なり1repositoryずつ管理する。
# refs: https://registry.terraform.io/providers/integrations/github/latest/docs/resources/app_installation_repository
# Purpose: Install a GitHub App on a specific repository individually.
# 用途: GitHub Appを個別のrepositoryにインストールする場合に使用する。
# Commented out: App installation is managed via github_app_installation_repositories which handles multiple repositories at once.
# コメントアウト理由: Appのインストールはgithub_app_installation_repositoriesで複数repositoryを一括管理しているため不要。
#
# resource "github_app_installation_repository" "this" {
#   # refs: https://registry.terraform.io/providers/integrations/github/latest/docs/resources/app_installation_repository
#
#   # (Required) The GitHub app installation id.
#   installation_id = "12345"
#
#   # (Required) The repository to install the app on.
#   repository = github_repository.this.name
# }
