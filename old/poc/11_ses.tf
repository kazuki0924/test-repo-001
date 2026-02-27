locals {
  ses = merge(var.ses, {
    domain_identity_name = var.ses.use_name_short_for_resource_name ? var.ses.name_short : "${var.common.prefix}ses-${var.ses.name_short}${var.common.suffix}"
    mail_from_subdomain  = "${var.ses.mail_from_subdomain}.${var.domain_name}"
  })
}

# [SES (Simple Email)]
# Provides an SES domain identity resource for verifying a domain to use with Amazon SES.
# SESでメール送信するためのドメイン検証リソース。送信元ドメインの所有権を証明し、なりすまし防止に必要なDKIM/SPFレコードを設定する基盤となる。

resource "aws_ses_domain_identity" "this" {
  # refs: https://registry.terraform.io/providers/hashicorp/aws/latest/docs/resources/ses_domain_identity

  # (Required) The domain name to assign to SES.
  domain = var.domain_name
}

# [IAM (Identity & Access Management)]
# Provides an IAM role policy for granting SES email sending permissions to the ECS task role.
# ECSタスクロールにSESメール送信権限を付与するインラインポリシー。ses:SendEmailとses:SendRawEmailを許可し、アプリケーションからのメール送信を可能にする。

resource "aws_iam_role_policy" "ecs_task_ses" {
  # refs: https://registry.terraform.io/providers/hashicorp/aws/latest/docs/resources/iam_role_policy

  # (Required) The name of the role policy.
  name = "${local.ecs.backend.task_role_name}-ses"

  # (Required) The name of the IAM role to associate the policy with.
  role = aws_iam_role.ecs_task.id

  # (Required) The inline policy document as a JSON formatted string.
  # Grants SES email sending permissions. Resource is restricted to the verified domain identity.
  # SESメール送信権限を付与する。リソースは検証済みドメインIDに限定する。
  policy = jsonencode({
    Version = "2012-10-17"
    Statement = [
      {
        Sid    = "AllowSESSendEmail"
        Effect = "Allow"
        Action = [
          "ses:SendEmail",
          "ses:SendRawEmail"
        ]
        Resource = aws_ses_domain_identity.this.arn
      }
    ]
  })
}

# [SES (Simple Email)]
# Provides an SES domain DKIM resource for generating DKIM tokens to authenticate emails.
# SES送信メールのDKIM署名に必要なトークンを生成する。受信側メールサーバーがメールの真正性を検証するために使用される。

resource "aws_ses_domain_dkim" "this" {
  # refs: https://registry.terraform.io/providers/hashicorp/aws/latest/docs/resources/ses_domain_dkim

  # (Required) Verified domain name to generate DKIM tokens for.
  domain = aws_ses_domain_identity.this.domain
}

# [Route 53]
# Provides Route 53 records for SES domain verification (TXT record).
# SESドメイン検証用のTXTレコード。AWSがドメインの所有権を確認するために使用する。

resource "aws_route53_record" "ses_verification" {
  # refs: https://registry.terraform.io/providers/hashicorp/aws/latest/docs/resources/route53_record

  # (Required) The name of the record.
  name = "_amazonses.${var.domain_name}"

  # (Required) DNS record type.
  type = "TXT"

  # (Required) ID of the Route 53 hosted zone.
  zone_id = aws_route53_zone.this.zone_id

  # (Required) The TTL of the record.
  ttl = 600

  # (Required) A string list of records.
  records = [aws_ses_domain_identity.this.verification_token]

  # (Optional) Whether Route 53 can change existing records of the same name if found.
  allow_overwrite = true
}

# [Route 53]
# Provides Route 53 CNAME records for SES DKIM verification.
# DKIM署名検証用のCNAMEレコード(3件)。受信側メールサーバーがDKIM公開鍵を取得し、メールの改ざんがないことを検証するために使用する。

resource "aws_route53_record" "ses_dkim" {
  # refs: https://registry.terraform.io/providers/hashicorp/aws/latest/docs/resources/route53_record
  for_each = toset(aws_ses_domain_dkim.this.dkim_tokens)

  # (Required) The name of the record.
  name = "${each.value}._domainkey"

  # (Required) DNS record type.
  type = "CNAME"

  # (Required) ID of the Route 53 hosted zone.
  zone_id = aws_route53_zone.this.zone_id

  # (Required) The TTL of the record.
  ttl = 600

  # (Required) A string list of records.
  records = ["${each.value}.dkim.amazonses.com"]

  # (Optional) Whether Route 53 can change existing records of the same name if found.
  allow_overwrite = true
}

# [Route 53]
# Provides a Route 53 TXT record for SPF (Sender Policy Framework) authentication.
# SPF認証用のTXTレコード。送信元ドメインからのメール送信をAmazon SESに許可し、受信側がスパムでないことを検証できるようにする。

resource "aws_route53_record" "ses_spf" {
  # refs: https://registry.terraform.io/providers/hashicorp/aws/latest/docs/resources/route53_record

  # (Required) The name of the record.
  name = var.domain_name

  # (Required) DNS record type.
  type = "TXT"

  # (Required) ID of the Route 53 hosted zone.
  zone_id = aws_route53_zone.this.zone_id

  # (Required) The TTL of the record.
  ttl = 600

  # (Required) A string list of records.
  # Include Amazon SES as an authorized sender for the domain.
  # Amazon SESをドメインの正当な送信者として許可する。~allはソフトフェイル(受信側が判断)。
  records = ["v=spf1 include:amazonses.com ~all"]

  # (Optional) Whether Route 53 can change existing records of the same name if found.
  allow_overwrite = true
}

# [SES (Simple Email)]
# Provides an SES domain MAIL FROM resource for configuring a custom MAIL FROM domain.
# カスタムMAIL FROMドメインを設定する。デフォルトのamazonses.comではなく自ドメインを使用することで、SPF/DMARCの整合性を高めメール到達率を向上させる。

resource "aws_ses_domain_mail_from" "this" {
  # refs: https://registry.terraform.io/providers/hashicorp/aws/latest/docs/resources/ses_domain_mail_from

  # (Required) Verified domain name to generate a MAIL FROM domain for.
  domain = aws_ses_domain_identity.this.domain

  # (Required) Subdomain (relative to the verified domain) which is to be used as the MAIL FROM address.
  mail_from_domain = local.ses.mail_from_subdomain

  # (Optional) The action that you want Amazon SES to take if it cannot successfully read the required MX record when you send an email.
  # Defaults to UseDefaultValue. Valid values: UseDefaultValue, RejectMessage.
  # UseDefaultValue: MXレコード未設定時はamazonses.comをMAIL FROMとして使用する。初期構築中の送信失敗を防ぐフォールバック設定。
  behavior_on_mx_failure = var.ses.behavior_on_mx_failure
}

# [Route 53]
# Provides a Route 53 MX record for the custom MAIL FROM domain.
# カスタムMAIL FROMドメインのMXレコード。SESがこのサブドメインからメールを送信できるようにするための設定。

resource "aws_route53_record" "ses_mail_from_mx" {
  # refs: https://registry.terraform.io/providers/hashicorp/aws/latest/docs/resources/route53_record

  # (Required) The name of the record.
  name = local.ses.mail_from_subdomain

  # (Required) DNS record type.
  type = "MX"

  # (Required) ID of the Route 53 hosted zone.
  zone_id = aws_route53_zone.this.zone_id

  # (Required) The TTL of the record.
  ttl = 600

  # (Required) A string list of records.
  # Priority 10 with the SES inbound SMTP endpoint for the region.
  # リージョンに対応するSESのSMTPエンドポイントを優先度10で指定する。
  records = ["10 feedback-smtp.${var.common.aws.region}.amazonses.com"]

  # (Optional) Whether Route 53 can change existing records of the same name if found.
  allow_overwrite = true
}

# [Route 53]
# Provides a Route 53 TXT record for SPF on the custom MAIL FROM subdomain.
# カスタムMAIL FROMサブドメインのSPFレコード。MAIL FROMドメインからのSES送信を正当なものとして認証する。

resource "aws_route53_record" "ses_mail_from_spf" {
  # refs: https://registry.terraform.io/providers/hashicorp/aws/latest/docs/resources/route53_record

  # (Required) The name of the record.
  name = local.ses.mail_from_subdomain

  # (Required) DNS record type.
  type = "TXT"

  # (Required) ID of the Route 53 hosted zone.
  zone_id = aws_route53_zone.this.zone_id

  # (Required) The TTL of the record.
  ttl = 600

  # (Required) A string list of records.
  records = ["v=spf1 include:amazonses.com ~all"]

  # (Optional) Whether Route 53 can change existing records of the same name if found.
  allow_overwrite = true
}

# [Route 53]
# Provides a Route 53 TXT record for DMARC (Domain-based Message Authentication, Reporting & Conformance).
# DMARC設定用のTXTレコード。SPFとDKIMの認証結果に基づいたメール処理ポリシーを公開し、なりすましメールの防止と認証失敗時のレポート受信を可能にする。

resource "aws_route53_record" "ses_dmarc" {
  # refs: https://registry.terraform.io/providers/hashicorp/aws/latest/docs/resources/route53_record

  # (Required) The name of the record.
  name = "_dmarc.${var.domain_name}"

  # (Required) DNS record type.
  type = "TXT"

  # (Required) ID of the Route 53 hosted zone.
  zone_id = aws_route53_zone.this.zone_id

  # (Required) The TTL of the record.
  ttl = 600

  # (Required) A string list of records.
  # p=none: Monitor mode (no enforcement) during initial deployment. Switch to p=quarantine or p=reject after confirming deliverability.
  # 初期段階はモニタリングモード(p=none)で運用。到達確認後にp=quarantineまたはp=rejectへ移行する。
  records = ["v=DMARC1; p=${var.ses.dmarc_policy}; rua=mailto:${var.ses.dmarc_rua_email}"]

  # (Optional) Whether Route 53 can change existing records of the same name if found.
  allow_overwrite = true
}

# ============================================================================
# The following resources are commented out as there is no current use case.
# Uncomment and add corresponding variables as needed.
# 以下のリソースは現時点でユースケースがないためコメントアウト。
# 必要に応じてコメントを外し、対応するvariableを追加して使用してください。
# ============================================================================

# [SES (Simple Email)]
# Provides an SES configuration set resource for tracking email sending events.
# メール送信イベント(配信、バウンス、クレーム等)のトラッキングを行う設定セット。CloudWatch MetricsやSNS通知と連携し、メール配信の監視・分析に使用する。
# refs: https://registry.terraform.io/providers/hashicorp/aws/latest/docs/resources/ses_configuration_set
# Purpose: Enable email sending event tracking (deliveries, bounces, complaints) for monitoring and analytics.
# 用途: メール配信状況の監視・分析が必要な場合に使用する。バウンス率の監視やSES送信クォータの管理に役立つ。
# Commented out: Initial SES setup focuses on domain verification and basic sending capabilities. Event tracking will be added when production monitoring requirements are defined.
# コメントアウト理由: 初期セットアップではドメイン検証と基本送信機能に集中する。本番環境のモニタリング要件が定まった段階でコメントを外す。
#
# resource "aws_ses_configuration_set" "this" {
#   # refs: https://registry.terraform.io/providers/hashicorp/aws/latest/docs/resources/ses_configuration_set
#
#   # (Required) Name of the configuration set.
#   name = local.ses.domain_identity_name
# }

# [SES (Simple Email)]
# Provides an SES email identity resource for verifying individual email addresses.
# 個別のメールアドレスを検証する。サンドボックスモードでは検証済みアドレスにのみ送信可能なため、テスト時に使用する。
# refs: https://registry.terraform.io/providers/hashicorp/aws/latest/docs/resources/ses_email_identity
# Purpose: Verify individual email addresses for sending/receiving in SES sandbox mode.
# 用途: サンドボックスモードでのテスト送信先アドレスの検証に使用する。本番環境でドメイン検証済みの場合は不要。
# Commented out: Domain-level verification is used instead. Individual email verification is only needed for sandbox testing.
# コメントアウト理由: ドメインレベルの検証を使用するため不要。サンドボックスでのテスト送信が必要な場合にコメントを外す。
#
# resource "aws_ses_email_identity" "this" {
#   # refs: https://registry.terraform.io/providers/hashicorp/aws/latest/docs/resources/ses_email_identity
#
#   # (Required) The email address to assign to SES.
#   email = "noreply@${var.domain_name}"
# }
