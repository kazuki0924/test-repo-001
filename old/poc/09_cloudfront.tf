locals {
  cloudfront = merge(var.cloudfront, {
    name = var.cloudfront.use_name_short_for_resource_name ? var.cloudfront.name_short : "${var.common.prefix}${var.cloudfront.resource_prefix}${var.cloudfront.name_short}${var.common.suffix}"
    oac_name = var.cloudfront.oac.use_name_short_for_resource_name ? var.cloudfront.oac.name_short : "${var.common.prefix}${var.cloudfront.oac.resource_prefix}${var.cloudfront.oac.name_short}${var.common.suffix}"
  })
}

# [CloudFront]
# Provides a CloudFront Origin Access Control resource for secure S3 access.
# CloudFrontからS3バケットへの安全なアクセスを制御するOAC。署名付きリクエストでS3のパブリックアクセスを不要にする。

resource "aws_cloudfront_origin_access_control" "this" {
  # refs: https://registry.terraform.io/providers/hashicorp/aws/latest/docs/resources/cloudfront_origin_access_control

  # (Required) A name that identifies the Origin Access Control.
  name = local.cloudfront.oac_name

  # (Optional) The description of the Origin Access Control.
  description = "OAC for POC frontend S3 bucket"

  # (Required) The type of origin that this Origin Access Control is for. Valid values: lambda, mediapackagev2, mediastore, s3.
  origin_access_control_origin_type = "s3"

  # (Required) Specifies which requests CloudFront signs. always, never, or no-override.
  signing_behavior = "always"

  # (Required) Determines how CloudFront authenticates requests to the origin. sigv4 is the only valid value.
  signing_protocol = "sigv4"

  lifecycle {
    create_before_destroy = true
  }
}

# Provides a CloudFront distribution resource for content delivery.
# フロントエンド静的アセット(S3)とバックエンドAPI(ALB)を単一ドメインで配信するCDN。HTTPS強制・HTTP/2・HTTP/3対応。
resource "aws_cloudfront_distribution" "this" {
  # refs: https://registry.terraform.io/providers/hashicorp/aws/latest/docs/resources/cloudfront_distribution

  # (Optional) Extra CNAMEs (alternate domain names) for this distribution.
  aliases = [var.domain_name, "www.${var.domain_name}"]

  # (Optional) Any comments you want to include about the distribution.
  comment = "POC distribution for ${var.domain_name}"

  # (Optional) Object that you want CloudFront to return when an end user requests the root URL.
  default_root_object = "index.html"

  # (Required) Whether the distribution is enabled to accept end user requests for content.
  enabled = true

  # (Optional) Maximum HTTP version to support. Allowed values: http1.1, http2, http2and3, http3. Default: http2.
  http_version = "http2and3"

  # (Optional) Whether the IPv6 is enabled for the distribution.
  is_ipv6_enabled = true

  # (Optional) Price class for this distribution. One of PriceClass_All, PriceClass_200, PriceClass_100.
  price_class = var.cloudfront.price_class

  # (Optional) Disables the distribution instead of deleting it when destroying the resource. Default: false.
  retain_on_delete = false

  # (Optional) If enabled, the resource will wait for the distribution status to change from InProgress to Deployed. Default: true.
  wait_for_deployment = true

  origin {
    # (Required) DNS domain name of the S3 bucket.
    domain_name = aws_s3_bucket.frontend.bucket_regional_domain_name

    # (Optional) Unique identifier of a CloudFront origin access control for this origin.
    origin_access_control_id = aws_cloudfront_origin_access_control.this.id

    # (Required) Unique identifier for the origin.
    origin_id = "s3-frontend"
  }

  origin {
    # (Required) DNS domain name of the ALB.
    domain_name = aws_lb.this.dns_name

    # (Required) Unique identifier for the origin.
    origin_id = "alb-backend"

    custom_origin_config {
      # (Required) HTTP port the custom origin listens on.
      http_port = 80

      # (Required) HTTPS port the custom origin listens on.
      https_port = 443

      # (Required) Origin protocol policy. One of http-only, https-only, or match-viewer.
      origin_protocol_policy = "https-only"

      # (Required) List of SSL/TLS protocols that CloudFront can use. Valid values: SSLv3, TLSv1, TLSv1.1, TLSv1.2.
      origin_ssl_protocols = ["TLSv1.2"]

      # (Optional) The Custom KeepAlive timeout, in seconds. Default: 5.
      origin_keepalive_timeout = 5

      # (Optional) The Custom Read timeout, in seconds. Default: 30.
      origin_read_timeout = 30
    }
  }

  default_cache_behavior {
    # (Required) Controls which HTTP methods CloudFront processes and forwards.
    allowed_methods = ["GET", "HEAD", "OPTIONS"]

    # (Required) Controls whether CloudFront caches the response to requests using the specified HTTP methods.
    cached_methods = ["GET", "HEAD"]

    # (Required) Value of ID for the origin.
    target_origin_id = "s3-frontend"

    # (Required) Protocol policy. One of allow-all, https-only, or redirect-to-https.
    viewer_protocol_policy = "redirect-to-https"

    # (Optional) Whether CloudFront automatically compresses content. Default: false.
    compress = true

    # (Optional) Default TTL in seconds.
    default_ttl = 86400

    # (Optional) Maximum TTL in seconds.
    max_ttl = 31536000

    # (Optional) Minimum TTL in seconds.
    min_ttl = 0

    forwarded_values {
      # (Required) Whether CloudFront forwards query strings.
      query_string = false

      cookies {
        # (Required) Whether CloudFront forwards cookies. all, none, or whitelist.
        forward = "none"
      }
    }
  }

  ordered_cache_behavior {
    # (Required) Pattern that specifies which requests this cache behavior applies to.
    path_pattern = "/api/*"

    # (Required) Controls which HTTP methods CloudFront processes and forwards.
    allowed_methods = ["DELETE", "GET", "HEAD", "OPTIONS", "PATCH", "POST", "PUT"]

    # (Required) Controls whether CloudFront caches the response.
    cached_methods = ["GET", "HEAD"]

    # (Required) Value of ID for the origin.
    target_origin_id = "alb-backend"

    # (Required) Protocol policy.
    viewer_protocol_policy = "redirect-to-https"

    # (Optional) Whether CloudFront automatically compresses content. Default: false.
    compress = true

    # API calls should not be cached
    default_ttl = 0
    max_ttl     = 0
    min_ttl     = 0

    forwarded_values {
      # (Required) Whether CloudFront forwards query strings.
      query_string = true

      # (Optional) Headers to forward.
      headers = ["Authorization", "Host", "Origin", "Accept"]

      cookies {
        # (Required) Whether CloudFront forwards cookies.
        forward = "all"
      }
    }
  }

  # Return index.html for 403 (S3 returns 403 for missing files)
  custom_error_response {
    error_code         = 403
    response_code      = 200
    response_page_path = "/index.html"
  }

  # Return index.html for 404
  custom_error_response {
    error_code         = 404
    response_code      = 200
    response_page_path = "/index.html"
  }

  # (Required) The restriction configuration for this distribution.
  restrictions {
    geo_restriction {
      # (Required) Method that you want to use to restrict distribution. none, whitelist, or blacklist.
      restriction_type = "none"

      # (Required) ISO 3166-1-alpha-2 codes for restricting content distribution.
      locations = []
    }
  }

  # (Required) The SSL configuration for this distribution.
  viewer_certificate {
    # (Optional) ARN of the AWS Certificate Manager certificate. Must be in us-east-1.
    acm_certificate_arn = aws_acm_certificate_validation.this.certificate_arn

    # (Optional) true if using the CloudFront domain name.
    cloudfront_default_certificate = false

    # (Optional) Minimum version of the SSL protocol. Default: TLSv1.
    minimum_protocol_version = "TLSv1.2_2021"

    # (Optional) How CloudFront serves HTTPS requests. One of vip, sni-only, or static-ip.
    ssl_support_method = "sni-only"
  }

  # (Optional) A map of tags to assign to the resource.
  tags = {
    Name      = local.cloudfront.name
    NameShort = var.cloudfront.name_short
  }

  lifecycle {
    ignore_changes = [
      tags["CreatedAt"],
      tags["CreatedDate"]
    ]
  }
}

# ============================================================================
# The following resources are commented out as there is no current use case.
# Uncomment and add corresponding variables as needed.
# 以下のリソースは現時点でユースケースがないためコメントアウト。
# 必要に応じてコメントを外し、対応するvariableを追加して使用してください。
# ============================================================================

# [CloudFront]
# Provides a CloudFront function resource for lightweight edge processing.
# CloudFront Functionsで軽量なエッジ処理を実行する。URLリライト、ヘッダー操作、リダイレクト等に使用する。
# refs: https://registry.terraform.io/providers/hashicorp/aws/latest/docs/resources/cloudfront_function
# Purpose: Execute lightweight JavaScript functions at CloudFront edge locations for URL rewriting,
#          header manipulation, or simple redirect logic.
# 用途: URLリライト(例: /path → /path/index.html)やセキュリティヘッダーの追加等、
#       軽量なリクエスト/レスポンス変換を行う場合に使用する。
# Commented out: No edge processing logic is required for the current POC distribution.
# コメントアウト理由: 現時点のPOC環境ではエッジ処理ロジックが不要なため。
#
# resource "aws_cloudfront_function" "this" {
#   # refs: https://registry.terraform.io/providers/hashicorp/aws/latest/docs/resources/cloudfront_function
#
#   # (Required) Unique name for the function.
#   name = "${local.cloudfront.name}-function"
#
#   # (Required) Identifier of the function's runtime. Valid values: cloudfront-js-1.0, cloudfront-js-2.0.
#   runtime = "cloudfront-js-2.0"
#
#   # (Required) Source code of the function.
#   code = file("${path.module}/functions/url-rewrite.js")
# }

# [CloudFront]
# Provides a CloudFront response headers policy for security and CORS headers.
# CloudFrontレスポンスヘッダーポリシーでセキュリティヘッダーやCORS設定を一元管理する。
# refs: https://registry.terraform.io/providers/hashicorp/aws/latest/docs/resources/cloudfront_response_headers_policy
# Purpose: Add security headers (CSP, HSTS, X-Frame-Options) and CORS headers to all responses
#          without modifying the origin application.
# 用途: オリジンアプリケーションを変更せずに、CSP・HSTS・X-Frame-Options等のセキュリティヘッダーや
#       CORS設定を全レスポンスに追加する場合に使用する。
# Commented out: Security headers are not yet configured for the POC environment.
# コメントアウト理由: POC環境ではセキュリティヘッダーの設定が未実施のため。本番環境での適用時にコメントを外す。
#
# resource "aws_cloudfront_response_headers_policy" "security" {
#   # refs: https://registry.terraform.io/providers/hashicorp/aws/latest/docs/resources/cloudfront_response_headers_policy
#
#   # (Required) A unique name to identify the response headers policy.
#   name = "${local.cloudfront.name}-security-headers"
#
#   security_headers_config {
#     strict_transport_security {
#       # (Required) The HSTS max-age directive.
#       access_control_max_age_sec = 31536000
#       include_subdomains         = true
#       preload                    = true
#       override                   = true
#     }
#
#     content_type_options {
#       override = true
#     }
#
#     frame_options {
#       frame_option = "DENY"
#       override     = true
#     }
#   }
# }
