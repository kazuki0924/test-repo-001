# GitHub provider shared variable definitions
# GitHub provider共通のvariable定義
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
#
# IMPORTANT: Variables used in resource modules (modules/resource/*/) MUST be defined in this
# provider-specific variables file (variables_github.tf), NOT in module-specific variables files
# (variables_<module>.tf). Only variables_common.tf and variables_<provider>.tf are symlinked
# to resource modules. Module-specific files (e.g., variables_org.tf) are only symlinked to
# their corresponding infra modules and root modules.
#
# 重要: resource module(modules/resource/*/)で使用する変数は、module固有の変数ファイル
# (variables_<module>.tf)ではなく、当provider固有の変数ファイル(variables_github.tf)に定義
# する必要があります。resource moduleにはvariables_common.tfとvariables_<provider>.tfのみが
# symlinkされるためです。module固有の変数ファイル(例: variables_org.tf)は対応するinfra module
# とroot moduleにのみsymlinkされます。
#
# Symlink targets:
#   infra/terraform/github/shared/variables_github.tf
#     -> infra/terraform/github/environments/<env>/<module>/variables_github.tf  (root module)
#     -> infra/terraform/github/modules/<module>/variables_github.tf             (infra module)
#     -> infra/terraform/github/modules/resource/<type>/variables_github.tf      (resource module)
