locals {
  acm = merge(var.acm, {
    name = var.acm.use_name_short_for_resource_name ? var.acm.name_short : "${var.common.prefix}${var.acm.resource_prefix}${var.acm.name_short}${var.common.suffix}"
  })
}

# [ACM (AWS Certificate Manager)]
# Provides an ACM certificate resource for CloudFront HTTPS termination.
# CloudFrontで使用するSSL/TLS証明書をACMで発行する。CloudFrontはus-east-1の証明書が必要なためセカンダリプロバイダーを使用。

resource "aws_acm_certificate" "this" {
  # refs: https://registry.terraform.io/providers/hashicorp/aws/latest/docs/resources/acm_certificate
  provider = aws.secondary # CloudFront requires certificates in us-east-1

  # (Optional) ARN of the private certificate authority (CA). Null for AWS public CA.
  certificate_authority_arn = null

  # (Optional) Certificate body for imported certificates. Null when requesting a new certificate.
  certificate_body = null

  # (Optional) Certificate chain for imported certificates. Null when requesting a new certificate.
  certificate_chain = null

  # (Required) Domain name for which the certificate should be issued.
  domain_name = var.domain_name

  # (Optional) Number of days before certificate expiration to start renewal process.
  early_renewal_duration = null

  # (Optional) Algorithm used to generate the certificate's private key. Valid values: RSA_1024, RSA_2048, RSA_4096, EC_prime256v1, EC_secp384r1.
  key_algorithm = "RSA_2048"

  # (Optional) Configuration block for certificate options.
  options {
    # (Optional) Controls certificate transparency logging. ENABLED logs certificate details to public logs.
    certificate_transparency_logging_preference = "ENABLED"
  }

  # (Optional) Private key for imported certificates. Null when requesting a new certificate.
  private_key = null

  # (Optional) Additional domain names covered by this certificate (SANs).
  subject_alternative_names = [
    "*.${var.domain_name}"
  ]

  # (Required) Method to validate domain ownership. DNS or EMAIL.
  validation_method = "DNS"

  lifecycle {
    create_before_destroy = true
    ignore_changes = [
      tags["CreatedAt"],
      tags["CreatedDate"]
    ]
  }

  # (Optional) A map of tags to assign to the resource.
  tags = {
    Name      = local.acm.name
    NameShort = var.acm.name_short
  }
}

# [Route 53]
# Provides a Route 53 record for ACM certificate DNS validation.
# ACM証明書のドメイン所有権を検証するためのDNSレコード。証明書発行の自動検証に使用。

resource "aws_route53_record" "cert_validation" {
  # refs: https://registry.terraform.io/providers/hashicorp/aws/latest/docs/resources/route53_record
  for_each = {
    for dvo in aws_acm_certificate.this.domain_validation_options : dvo.domain_name => {
      name   = dvo.resource_record_name
      record = dvo.resource_record_value
      type   = dvo.resource_record_type
    }
  }

  # (Optional) Whether to allow Route 53 to override existing records if they exist.
  allow_overwrite = true

  # (Required) DNS record name.
  name = each.value.name

  # (Required) DNS record value.
  records = [each.value.record]

  # (Required) Time to Live in seconds for the DNS record.
  ttl = 60

  # (Required) DNS record type.
  type = each.value.type

  # (Required) ID of the Route 53 hosted zone.
  zone_id = aws_route53_zone.this.zone_id
}

# [ACM (AWS Certificate Manager)]
# Represents a successful validation of an ACM certificate using DNS method.
# ACM証明書のDNS検証が完了したことを表すリソース。証明書が使用可能になるまで待機する。

resource "aws_acm_certificate_validation" "this" {
  # refs: https://registry.terraform.io/providers/hashicorp/aws/latest/docs/resources/acm_certificate_validation
  provider = aws.secondary # Must match the certificate's provider

  # (Required) ARN of the certificate to validate.
  certificate_arn = aws_acm_certificate.this.arn

  # (Optional) List of FQDNs for the validation records.
  validation_record_fqdns = [for record in aws_route53_record.cert_validation : record.fqdn]

  timeouts {
    create = var.acm.timeouts[var.common.env == "prod" ? "prod" : "non-prod"].create
  }
}
