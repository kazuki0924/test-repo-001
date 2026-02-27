# Module-specific variable definitions for the "dns_delegated" module
# dns_delegatedモジュール固有のvariable定義
#
# This file is automatically symlinked to the dns_delegated infra module and its root module
# when running terragrunt commands (e.g., `terragrunt run plan --all`).
# Changes to this file are reflected in the dns_delegated module only. Do not manually copy — symlinks
# are created by terragrunt hooks in root.hcl.
#
# Note: This file is NOT symlinked to resource modules (modules/resource/*/).
# Variables needed by resource modules must be defined in variables_aws.tf instead.
#
# 当ファイルはterragruntコマンド実行時(e.g. `terragrunt run plan --all`)にdns_delegatedのinfra moduleと
# root moduleにsymbolic linkが自動作成されるため、手動でコピーして用意する必要はありません。
# オリジナルのファイルの変更がdns_delegated moduleに自動的に反映されます。
#
# 注意: 当ファイルはresource module(modules/resource/*/)にはsymlinkされません。
# resource moduleで使用する変数はvariables_aws.tfに定義してください。

variable "subdomain" {
  description = "Amazon Route 53 DNS subdomain hosted zone for child account"
  sensitive   = false
  nullable    = false

  type = object({
    # (Required) The parent domain name (e.g., "example.com").
    # 親ドメイン名。platformアカウントのdns_root moduleで管理されるドメインを指定する。
    parent_domain_name = optional(string, "example.com")

    # (Optional) The subdomain prefix to create under the parent domain (e.g., "dev" for dev.example.com).
    # 親ドメインの下に作成するサブドメインのプレフィックス。
    # NOTE: null triggers fallback to var.common.env (auto-derived environment name from terragrunt).
    # NOTE: nullの場合、var.common.env(terragruntのlocal.envから自動導出される環境名)にフォールバックする。
    subdomain_prefix = optional(string, null)

    # (Optional) A comment for the hosted zone.
    # ホストゾーンの説明コメント。
    comment = optional(string, "Managed by Terraform")

    force_destroy = optional(object({
      non-prod = optional(bool, true)
      prod     = optional(bool, false)
    }), {})

    timeouts = optional(object({
      non-prod = optional(object({
        create = optional(string, "10m")
        delete = optional(string, "10m")
      }), {})
      prod = optional(object({
        create = optional(string, "30m")
        delete = optional(string, "30m")
      }), {})
    }), {})
  })

  validation {
    condition     = can(regex("^[a-z0-9][a-z0-9.-]+[a-z0-9]$", var.subdomain.parent_domain_name))
    error_message = "subdomain.parent_domain_nameは有効なドメイン名形式で指定してください"
  }

  validation {
    condition     = var.subdomain.subdomain_prefix == null || can(regex("^[a-z0-9][a-z0-9-]*[a-z0-9]$", var.subdomain.subdomain_prefix))
    error_message = "subdomain.subdomain_prefixは有効なサブドメイン名形式で指定してください(英小文字、数字、ハイフンのみ、またはnull)"
  }

  default = {
    parent_domain_name = "example.com"
    subdomain_prefix   = null
  }
}
