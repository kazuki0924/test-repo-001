# [Route 53]
# Provides Route53 DNS records for the POC domain using the hosted zone from dns_delegated or dns_root module.
# dns_delegatedまたはdns_rootモジュールが作成したホストゾーンを使用して、POCドメインのDNSレコードを管理する。
# ACM証明書のDNS検証レコードとCloudFrontへのAliasレコードを含む。
# カスタムドメインが設定されていない場合(route53_zone_id/domain_nameが空)、Route53リソースは作成されない。

# [Route 53]
# Provides a Route53 record resource for ACM certificate DNS validation.
# ACM証明書のDNS検証に必要なCNAMEレコード。証明書の発行に必要なドメイン所有権の証明を自動化する。
resource "aws_route53_record" "cert_validation" {
  # refs: https://registry.terraform.io/providers/hashicorp/aws/latest/docs/resources/route53_record
  for_each = local.enable_custom_domain ? {
    for dvo in aws_acm_certificate.this[0].domain_validation_options : dvo.domain_name => {
      name   = dvo.resource_record_name
      type   = dvo.resource_record_type
      record = dvo.resource_record_value
    }
  } : {}

  # (Required) The ID of the hosted zone to contain this record.
  zone_id = var.route53_zone_id

  # (Required) The name of the record.
  name = each.value.name

  # (Required) The record type.
  type = each.value.type

  # (Required for non-alias records) The TTL of the record.
  ttl = 60

  # (Required for non-alias records) A string list of records.
  records = [each.value.record]
}

# [Route 53]
# Provides a Route53 record resource to point the domain to CloudFront.
# ドメインからCloudFrontディストリビューションへのAliasレコード。DNSレベルでのルーティングを設定する。
resource "aws_route53_record" "app" {
  # refs: https://registry.terraform.io/providers/hashicorp/aws/latest/docs/resources/route53_record
  count = local.enable_custom_domain ? 1 : 0

  # (Required) The ID of the hosted zone to contain this record.
  zone_id = var.route53_zone_id

  # (Required) The name of the record.
  name = var.domain_name

  # (Required) The record type.
  type = "A"

  alias {
    # (Required) DNS domain name for a CloudFront distribution, S3 bucket, ELB, or another resource record set in this hosted zone.
    name = aws_cloudfront_distribution.this.domain_name

    # (Required) Hosted zone ID for a CloudFront distribution, S3 bucket, ELB, or Route 53 hosted zone.
    zone_id = aws_cloudfront_distribution.this.hosted_zone_id

    # (Required) Set to true if you want Route 53 to determine whether to respond to DNS queries using this resource record set.
    evaluate_target_health = false
  }
}
