# [ACM (Certificate Manager)]
# Provides an ACM certificate resource for HTTPS.
# CloudFrontディストリビューションで使用するSSL/TLS証明書を管理する。DNS検証方式でドメイン所有権を自動的に証明する。
# カスタムドメインが設定されていない場合(route53_zone_id/domain_nameが空)、ACMリソースは作成されない。

locals {
  enable_custom_domain = var.route53_zone_id != "" && var.domain_name != ""
  acm = {
    name = var.acm.use_name_short_for_resource_name ? var.acm.name_short : "${var.common.prefix}${var.acm.resource_prefix}${var.acm.name_short}${var.common.suffix}"
  }
}

# ACM certificate must be in us-east-1 for CloudFront.
# CloudFrontで使用する証明書はus-east-1リージョンに作成する必要がある。
resource "aws_acm_certificate" "this" {
  # refs: https://registry.terraform.io/providers/hashicorp/aws/latest/docs/resources/acm_certificate
  count    = local.enable_custom_domain ? 1 : 0
  provider = aws.secondary

  # (Required) Domain name for which the certificate should be issued.
  domain_name = var.domain_name

  # (Optional) Which method to use for validation. DNS or EMAIL are valid.
  validation_method = "DNS"

  # (Optional) Configuration block used to specify information about the initial validation of each domain name.
  # Not needed for simple single-domain certificates.

  # (Optional) A map of tags to assign to the resource.
  tags = {
    Name      = local.acm.name
    NameShort = var.acm.name_short
  }

  lifecycle {
    create_before_destroy = true
    ignore_changes = [
      tags["CreatedAt"],
      tags["CreatedDate"]
    ]
  }

}

# [ACM (Certificate Manager)]
# Represents a successful validation of an ACM certificate.
# ACM証明書のDNS検証完了を待機するリソース。Route53にCNAMEレコードを作成後、AWS側の検証完了を確認する。
resource "aws_acm_certificate_validation" "this" {
  # refs: https://registry.terraform.io/providers/hashicorp/aws/latest/docs/resources/acm_certificate_validation
  count    = local.enable_custom_domain ? 1 : 0
  provider = aws.secondary

  # (Required) ARN of the certificate that is being validated.
  certificate_arn = aws_acm_certificate.this[0].arn

  # (Optional) List of FQDNs that implement the validation.
  validation_record_fqdns = [for r in aws_route53_record.cert_validation : r.fqdn]
}
