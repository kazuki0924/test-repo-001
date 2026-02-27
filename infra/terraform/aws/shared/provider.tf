# AWS provider configuration
# AWS providerの設定
#
# This file is automatically symlinked to ALL AWS infra modules, resource modules, and root modules
# when running terragrunt commands (e.g., `terragrunt run plan --all`).
# Changes to this file are reflected in every AWS module. Do not manually copy — symlinks are created
# by terragrunt hooks in root.hcl.
#
# 当ファイルはterragruntコマンド実行時(e.g. `terragrunt run plan --all`)に全AWS module配下の
# infra module・resource module・root moduleにsymbolic linkが自動作成されるため、
# 手動でコピーして用意する必要はありません。
# オリジナルのファイルの変更が常に全てのAWS moduleに反映されます。

# refs: https://developer.hashicorp.com/terraform/language/providers/configuration
provider "aws" {
  # refs: https://registry.terraform.io/providers/hashicorp/aws/latest/docs
  region = var.common.aws.region

  default_tags {
    tags = merge({ Region = var.common.aws.region }, var.common.aws.default_tags)
  }
}

provider "aws" {
  alias = "secondary"
  # refs: https://registry.terraform.io/providers/hashicorp/aws/latest/docs
  region = var.common.aws.secondary_region

  default_tags {
    tags = merge({ Region = var.common.aws.secondary_region }, var.common.aws.default_tags)
  }
}
