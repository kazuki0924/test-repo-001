# Cross-provider shared data source definitions
# Provider横断の共通data source定義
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

data "aws_caller_identity" "current" {
  # refs: https://registry.terraform.io/providers/hashicorp/aws/latest/docs/data-sources/caller_identity
}

# Get current AWS region
data "aws_region" "current" {
  # refs: https://registry.terraform.io/providers/hashicorp/aws/latest/docs/data-sources/region
  endpoint = null
}

# Get a list of available Availability Zones in the specified region
data "aws_availability_zones" "available" {
  # refs: https://registry.terraform.io/providers/hashicorp/aws/latest/docs/data-sources/availability_zones
  all_availability_zones = false
  exclude_names          = []
  exclude_zone_ids       = []

  filter {
    name   = "state"
    values = ["available"]
  }

  state = "available"
}
