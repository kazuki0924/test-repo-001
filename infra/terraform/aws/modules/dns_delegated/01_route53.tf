# ============================================================================
# DNS Delegated Module
# ============================================================================
#
# This module creates a Route 53 hosted zone for a subdomain in a child account
# (e.g., dev.example.com in the project-a-dev account). The NS records output
# by this module must be registered in the parent hosted zone (managed by the
# dns_root module in the platform account) to complete the delegation.
#
# 子アカウント(例: project-a-devアカウント)でサブドメインのRoute 53ホストゾーンを作成する。
# 本モジュールが出力するNSレコードを、platformアカウントのdns_root moduleで親ホストゾーンに
# 登録することで、DNS委任が完成する。
#
# Usage flow:
#   1. Apply this module in the child account → creates hosted zone for dev.example.com
#   2. Copy the output name_servers to the dns_root module's subdomain_delegations variable
#   3. Apply the dns_root module in the platform account → creates NS delegation record
#
# 利用フロー:
#   1. 子アカウントで本モジュールを適用 → dev.example.comのホストゾーン作成
#   2. 出力されたname_serversをdns_root moduleのsubdomain_delegations変数にコピー
#   3. platformアカウントでdns_root moduleを適用 → NS委任レコード作成
# ============================================================================

locals {
  # Resolve the subdomain prefix: use explicit value if set, otherwise fall back to the environment name
  # サブドメインプレフィックスの解決: 明示的に指定されていればその値を、未指定(null)ならvar.common.env(環境名)を使用する
  subdomain_prefix = coalesce(var.subdomain.subdomain_prefix, var.common.env)

  # Construct the full subdomain FQDN
  # サブドメインのFQDNを構築(例: "dev.example.com")
  subdomain_fqdn = "${local.subdomain_prefix}.${var.subdomain.parent_domain_name}"
}

# [Route 53]

# [Hosted Zone]
# Provides a Route 53 hosted zone resource for the subdomain.
# 子アカウントでサブドメインのDNSレコードを管理するホストゾーン。このホストゾーンのNSレコードを
# 親ドメインのホストゾーンに登録することで、サブドメイン宛のDNSクエリが本アカウントに委任される。
resource "aws_route53_zone" "this" {
  # refs: https://registry.terraform.io/providers/hashicorp/aws/latest/docs/resources/route53_zone

  # (Required) This is the name of the hosted zone.
  name = local.subdomain_fqdn

  # (Optional) A comment for the hosted zone.
  comment = "${var.subdomain.comment} - ${local.subdomain_fqdn}"

  # (Optional) Whether to destroy all records (except default SOA and NS) in the zone when destroying the zone.
  force_destroy = lookup(var.subdomain.force_destroy, var.common.env == "prod" ? "prod" : "non-prod", false)

  # (Optional) A map of tags to assign to the zone.
  tags = {
    Name      = "${var.common.prefix}route53-${local.subdomain_fqdn}${var.common.suffix}"
    NameShort = "route53-${local.subdomain_fqdn}"
  }

  lifecycle {
    ignore_changes = [
      tags["CreatedAt"],
      tags["CreatedDate"]
    ]
  }
}
