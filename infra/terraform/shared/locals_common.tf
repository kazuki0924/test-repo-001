# Cross-provider shared locals definitions
# Provider横断の共通locals定義
#
# This file is automatically symlinked to ALL infra modules, resource modules, and root modules
# across ALL providers (aws, github, etc.) when running terragrunt commands (e.g., `terragrunt run plan --all`).
# Changes to this file are reflected in every module. Do not manually copy — symlinks are created
# by terragrunt hooks in root.hcl.
#
# 当ファイルはterragruntコマンド実行時(e.g. `terragrunt run plan --all`)に全provider配下の
# infra module・resource module・root moduleにsymbolic linkが自動作成されるため、
# 手動でコピーして用意する必要はありません。
# オリジナルのファイルの変更が常に全てのmoduleに反映されます。

locals {
  common = {
    aws_account_id = data.aws_caller_identity.current.account_id
  }
}
