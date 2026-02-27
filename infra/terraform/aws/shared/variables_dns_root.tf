# Module-specific variable definitions for the "dns_root" module
# dns_rootモジュール固有のvariable定義
#
# This file is automatically symlinked to the dns_root infra module and its root module
# when running terragrunt commands (e.g., `terragrunt run plan --all`).
# Changes to this file are reflected in the dns_root module only. Do not manually copy — symlinks
# are created by terragrunt hooks in root.hcl.
#
# Note: This file is NOT symlinked to resource modules (modules/resource/*/).
# Variables needed by resource modules must be defined in variables_aws.tf instead.
#
# 当ファイルはterragruntコマンド実行時(e.g. `terragrunt run plan --all`)にdns_rootのinfra moduleと
# root moduleにsymbolic linkが自動作成されるため、手動でコピーして用意する必要はありません。
# オリジナルのファイルの変更がdns_root moduleに自動的に反映されます。
#
# 注意: 当ファイルはresource module(modules/resource/*/)にはsymlinkされません。
# resource moduleで使用する変数はvariables_aws.tfに定義してください。

variable "dns" {
  description = "Amazon Route 53 DNS hosted zone for domain management"
  sensitive   = false
  nullable    = false

  type = object({
    # (Required) The primary domain name for the hosted zone (e.g., "example.com").
    # ホストゾーンのプライマリドメイン名。platformアカウントで一元管理するドメインを指定する。
    domain_name = optional(string, "example.com")

    # (Optional) A comment for the hosted zone.
    # ホストゾーンの説明コメント。
    comment = optional(string, "Managed by Terraform")

    force_destroy = optional(object({
      non-prod = optional(bool, true)
      prod     = optional(bool, false)
    }), {})

    # (Optional) Subdomain delegations to child accounts.
    # 子アカウントへのサブドメイン委任設定。各子アカウントのホストゾーンのNSレコードを親ホストゾーンに登録することで、
    # DNSクエリを子アカウントに委任する。
    subdomain_delegations = optional(list(object({
      # (Required) The subdomain name to delegate (e.g., "dev" for dev.example.com).
      # 委任するサブドメイン名。親ドメインに対する相対名を指定する(例: "dev" → dev.example.com)。
      name_short = optional(string, "dev")
      # (Optional) The NS records of the child hosted zone. If omitted, auto-resolved from dns_ns_records
      # (populated by accounts.yml via terragrunt.hcl). Can also be specified manually.
      # 子ホストゾーンのNSレコード。省略時はdns_ns_records(accounts.yml経由でterragrunt.hclから渡される)
      # から自動解決される。手動指定も可能。
      name_servers = optional(list(string), [])
      # (Optional) The TTL of the NS delegation record in seconds.
      # NS委任レコードのTTL(秒)。デフォルトは172800秒(48時間)でRoute 53の標準的なNSレコードTTL。
      ttl = optional(number, 172800)
    })), [])

    # (Optional) DNS records to create directly in the parent hosted zone.
    # 親ホストゾーンに直接作成するDNSレコード。prodアカウントで親ドメイン(example.com)を
    # そのまま使用する場合、サブドメイン委任ではなくここでAlias/CNAMEレコードを定義する。
    # This is useful when the prod environment uses the parent domain directly
    # (e.g., example.com → CloudFront) instead of a subdomain (e.g., prod.example.com).
    records = optional(list(object({
      # (Required) A short identifier for the record (used as the for_each key).
      # レコードの短い識別子(for_eachのキーとして使用)。
      name_short = string
      # (Required) The record name. Use "" for the apex domain, or a subdomain like "www".
      # レコード名。親ドメイン自体(apex)の場合は""、サブドメインの場合は"www"等を指定する。
      name = string
      # (Required) The DNS record type (e.g., "A", "AAAA", "CNAME", "MX", "TXT").
      # DNSレコードタイプ。
      type = string
      # (Optional) The TTL of the record in seconds. Not used for alias records.
      # レコードのTTL(秒)。aliasレコードの場合は使用されない。
      ttl = optional(number, 300)
      # (Optional) A list of record values. Used for standard (non-alias) records.
      # レコード値のリスト。標準レコード(alias以外)で使用する。
      values = optional(list(string), [])
      # (Optional) Alias record configuration for AWS resources (CloudFront, ALB, S3, etc.).
      # AWSリソース(CloudFront, ALB, S3等)へのAliasレコード設定。
      # NOTE: null means "this record is not an alias". Alias and non-alias records are mutually exclusive.
      # NOTE: nullは「エイリアスレコードではない」を意味する。エイリアスと通常レコードは排他。
      alias = optional(object({
        # (Required) DNS domain name of the target resource.
        # ターゲットリソースのDNSドメイン名。
        name = string
        # (Required) Hosted zone ID of the target resource.
        # ターゲットリソースのホストゾーンID。
        zone_id = string
        # (Optional) Whether Route 53 checks health of target resource.
        # Route 53がターゲットリソースのヘルスチェックを行うかどうか。
        evaluate_target_health = optional(bool, false)
      }), null)
    })), [])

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
    condition     = can(regex("^[a-z0-9][a-z0-9.-]+[a-z0-9]$", var.dns.domain_name))
    error_message = "dns.domain_nameは有効なドメイン名形式で指定してください"
  }

  default = {
    domain_name = "example.com"
  }
}

variable "dns_ns_records" {
  description = "accounts.ymlから読み込まれるNSレコードマップ (subdomain_prefix => name_servers)"
  sensitive   = false
  nullable    = false

  # Map of subdomain prefix to list of NS record values
  # e.g., { "dev" = ["ns-xxx.awsdns-xx.org", ...], "stg" = ["ns-yyy.awsdns-yy.org", ...] }
  type    = map(list(string))
  default = {}
}
