# GitHub provider configuration
# GitHub providerの設定
#
# This file is automatically symlinked to ALL GitHub infra modules, resource modules, and root modules
# when running terragrunt commands (e.g., `terragrunt run plan --all`).
# Changes to this file are reflected in every GitHub module. Do not manually copy — symlinks are created
# by terragrunt hooks in root.hcl.
#
# 当ファイルはterragruntコマンド実行時(e.g. `terragrunt run plan --all`)に全GitHub module配下の
# infra module・resource module・root moduleにsymbolic linkが自動作成されるため、
# 手動でコピーして用意する必要はありません。
# オリジナルのファイルの変更が常に全てのGitHub moduleに反映されます。

# refs: https://developer.hashicorp.com/terraform/language/providers/configuration
provider "github" {
  # refs: https://registry.terraform.io/providers/integrations/github/latest/docs
  token = var.secrets.github.token
  owner = var.common.github.org
}
