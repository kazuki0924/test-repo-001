# ============================================================================
# DNS Root Module
# ============================================================================
#
# This module manages the primary Route 53 hosted zone for the domain in the
# platform account, and creates NS delegation records for subdomains managed
# by child accounts (e.g., dev, stg).
#
# For the prod environment, the parent domain (e.g., example.com) can be used
# directly by creating alias/CNAME records in this module's `records` variable,
# instead of delegating to a subdomain (e.g., prod.example.com).
#
# platformアカウントでドメインのRoute 53ホストゾーンを一元管理し、
# 子アカウント(dev, stg等)が管理するサブドメインへのNS委任レコードを作成する。
# prod環境では、サブドメイン委任(prod.example.com)を使わず、親ドメイン(example.com)を
# そのまま使用できる。その場合は `records` 変数でAlias/CNAMEレコードを定義する。
#
# Architecture:
#   Platform account (this module) → Route 53 hosted zone for example.com
#     ├── NS delegation record: dev.example.com → dev account's NS servers
#     ├── NS delegation record: stg.example.com → stg account's NS servers
#     └── Alias record: example.com → prod CloudFront / ALB (direct, no delegation)
#
# DNS委任の仕組み:
#   1. platformアカウントで親ドメインのホストゾーンを作成
#   2. 子アカウントでサブドメインのホストゾーンを作成(dns_delegated module)
#   3. 子アカウントのNSレコードを親ホストゾーンに登録(本モジュール)
#   4. DNSクエリがサブドメイン宛の場合、自動的に子アカウントに委任される
#   5. prod環境では親ドメインを直接使用可能(recordsでAlias/CNAMEレコードを定義)
# ============================================================================

locals {
  subdomain_delegations = [
    for delegation in var.dns.subdomain_delegations : merge(delegation, {
      # Construct the full subdomain name (e.g., "dev.example.com")
      # サブドメインのFQDNを構築(例: "dev.example.com")
      fqdn = "${delegation.name_short}.${var.dns.domain_name}"
      # Auto-resolve NS records: use explicit name_servers if provided, otherwise resolve from dns_ns_records (accounts.yml)
      # NSレコードの自動解決: name_serversが明示指定されていればそれを使用し、なければdns_ns_records(accounts.yml)から解決する
      resolved_name_servers = length(delegation.name_servers) > 0 ? delegation.name_servers : try(var.dns_ns_records[delegation.name_short], [])
    })
  ]
}

# [Route 53]

# [Hosted Zone]
# Provides a Route 53 hosted zone resource for DNS management.
# ドメインのDNSレコードを一元管理するホストゾーン。platformアカウントで親ドメインを管理し、
# サブドメインの委任を通じてマルチアカウント構成のDNSを実現する。
resource "aws_route53_zone" "this" {
  # refs: https://registry.terraform.io/providers/hashicorp/aws/latest/docs/resources/route53_zone

  # (Required) This is the name of the hosted zone.
  name = var.dns.domain_name

  # (Optional) A comment for the hosted zone.
  comment = var.dns.comment

  # (Optional) Whether to destroy all records (except default SOA and NS) in the zone when destroying the zone.
  force_destroy = lookup(var.dns.force_destroy, var.common.env == "prod" ? "prod" : "non-prod", false)

  # (Optional) A map of tags to assign to the zone.
  tags = {
    Name      = "${var.common.prefix}route53-${var.dns.domain_name}${var.common.suffix}"
    NameShort = "route53-${var.dns.domain_name}"
  }

  lifecycle {
    ignore_changes = [
      tags["CreatedAt"],
      tags["CreatedDate"]
    ]
  }
}

# [NS Delegation Records]
# Provides a Route 53 record resource for subdomain delegation.
# サブドメインを子アカウントのホストゾーンに委任するNSレコード。子アカウントのホストゾーン作成時に
# 出力されるNSレコード値を指定することで、DNSクエリが自動的に子アカウントにルーティングされる。
resource "aws_route53_record" "subdomain_delegation" {
  # refs: https://registry.terraform.io/providers/hashicorp/aws/latest/docs/resources/route53_record
  # Only create delegation records for subdomains that have resolved NS records
  # NSレコードが解決できたサブドメインのみ委任レコードを作成する
  for_each = {
    for delegation in local.subdomain_delegations : delegation.name_short => delegation
    if length(delegation.resolved_name_servers) > 0
  }

  # (Required) The name of the record.
  name = each.value.fqdn

  # (Required) DNS record type. NS records delegate authority to the specified name servers.
  type = "NS"

  # (Required) ID of the Route 53 hosted zone.
  zone_id = aws_route53_zone.this.zone_id

  # (Required) The TTL of the record.
  ttl = each.value.ttl

  # (Required) A string list of records for the NS delegation.
  # Auto-resolved from dns_ns_records (accounts.yml) or explicitly specified in subdomain_delegations.
  # dns_ns_records(accounts.yml)から自動解決、またはsubdomain_delegationsで明示指定。
  records = each.value.resolved_name_servers

  # (Optional) Whether Route 53 can change existing records of the same name if found.
  allow_overwrite = true
}

# [DNS Records]
# Provides Route 53 records directly in the parent hosted zone.
# 親ホストゾーンに直接DNSレコードを作成する。prod環境で親ドメイン(example.com)を
# CloudFrontやALBに向ける場合など、サブドメイン委任を使わないケースで利用する。
resource "aws_route53_record" "this" {
  # refs: https://registry.terraform.io/providers/hashicorp/aws/latest/docs/resources/route53_record
  for_each = { for record in var.dns.records : record.name_short => record }

  # (Required) The name of the record. Empty string means the apex domain.
  name = each.value.name != "" ? "${each.value.name}.${var.dns.domain_name}" : var.dns.domain_name

  # (Required) DNS record type.
  type = each.value.type

  # (Required) ID of the Route 53 hosted zone.
  zone_id = aws_route53_zone.this.zone_id

  # (Optional) Whether Route 53 can change existing records of the same name if found.
  allow_overwrite = true

  # TTL is only used for standard (non-alias) records.
  ttl     = each.value.alias == null ? each.value.ttl : null
  records = each.value.alias == null ? each.value.values : null

  # Alias configuration for AWS resources (CloudFront, ALB, S3, etc.).
  # AWSリソースへのAliasレコード設定。
  dynamic "alias" {
    for_each = each.value.alias != null ? [each.value.alias] : []
    content {
      name                   = alias.value.name
      zone_id                = alias.value.zone_id
      evaluate_target_health = alias.value.evaluate_target_health
    }
  }
}
