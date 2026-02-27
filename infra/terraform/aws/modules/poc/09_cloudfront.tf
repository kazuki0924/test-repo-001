# [CloudFront]
# Provides a CloudFront web distribution resource for the frontend SPA and API proxy.
# フロントエンドSPAの配信とAPIリクエストのプロキシを行うCloudFrontディストリビューション。S3オリジンとALBオリジンを組み合わせる。

locals {
  cloudfront = {
    name = var.cloudfront.use_name_short_for_resource_name ? var.cloudfront.name_short : "${var.common.prefix}${var.cloudfront.resource_prefix}${var.cloudfront.name_short}${var.common.suffix}"
  }
  cloudfront_oac = {
    name = var.cloudfront.oac.use_name_short_for_resource_name ? var.cloudfront.oac.name_short : "${var.common.prefix}${var.cloudfront.oac.resource_prefix}${var.cloudfront.oac.name_short}${var.common.suffix}"
  }
}

# [CloudFront]
# Manages an AWS CloudFront Origin Access Control.
# S3バケットへのアクセスをCloudFront経由のみに制限するOrigin Access Controlを管理する。
resource "aws_cloudfront_origin_access_control" "this" {
  # refs: https://registry.terraform.io/providers/hashicorp/aws/latest/docs/resources/cloudfront_origin_access_control

  # (Required) A name that identifies the Origin Access Control.
  name = local.cloudfront_oac.name

  # (Optional) A description of the Origin Access Control.
  description = "OAC for POC frontend S3 bucket"

  # (Required) The type of origin that this Origin Access Control is for. Valid values are lambda, mediapackagev2, mediastore, s3, and appsync.
  origin_access_control_origin_type = "s3"

  # (Required) Specifies which requests CloudFront signs. Valid values are always, never, and no-override.
  signing_behavior = "always"

  # (Required) Determines how CloudFront signs (authenticates) requests. Valid value is sigv4.
  signing_protocol = "sigv4"
}

resource "aws_cloudfront_distribution" "this" {
  # refs: https://registry.terraform.io/providers/hashicorp/aws/latest/docs/resources/cloudfront_distribution

  # (Required) Whether the distribution is enabled to accept end user requests for content.
  enabled = true

  # (Optional) Object that you want CloudFront to return when an end user requests the root URL.
  default_root_object = "index.html"

  # (Optional) Extra CNAMEs (alternate domain names), if any, for this distribution.
  # カスタムドメインが設定されていない場合はaliasを設定しない(CloudFrontデフォルトドメインを使用)。
  aliases = local.enable_custom_domain ? [var.domain_name] : []

  # (Optional) The price class for this distribution. Valid values are PriceClass_All, PriceClass_200, PriceClass_100.
  price_class = var.cloudfront.price_class

  # (Optional) Any comments you want to include about the distribution.
  comment = "POC frontend distribution"

  # (Optional) If enabled, the resource will wait for the distribution status to change from InProgress to Deployed.
  wait_for_deployment = true

  # (Optional) The WAF Web ACL id to associate with the distribution.
  web_acl_id = null

  # (Optional) If you want CloudFront to respond to IPv6 DNS requests with an IPv6 address.
  is_ipv6_enabled = true

  # (Optional) The HTTP version to use for this distribution. Valid values are http1.1, http2, http2and3, and http3.
  http_version = "http2and3"

  # S3 origin for frontend static assets
  # フロントエンド静的アセットのS3オリジン
  origin {
    # (Required) DNS domain name of either the S3 bucket, or web site of your custom origin.
    domain_name = aws_s3_bucket.frontend.bucket_regional_domain_name

    # (Required) Unique identifier for the origin.
    origin_id = "s3-frontend"

    # (Optional) Unique identifier of a CloudFront origin access control for this origin.
    origin_access_control_id = aws_cloudfront_origin_access_control.this.id
  }

  # ALB origin for API proxy
  # APIリクエストをバックエンドALBへプロキシするオリジン
  origin {
    # (Required) DNS domain name of either the S3 bucket, or web site of your custom origin.
    domain_name = aws_lb.this.dns_name

    # (Required) Unique identifier for the origin.
    origin_id = "alb-backend"

    custom_origin_config {
      # (Required) HTTP port the custom origin listens on.
      http_port = 80

      # (Required) HTTPS port the custom origin listens on.
      https_port = 443

      # (Required) Origin protocol policy to apply to your origin. One of http-only, https-only, or match-viewer.
      origin_protocol_policy = "http-only"

      # (Required) SSL/TLS protocols that you want CloudFront to use when communicating with your origin over HTTPS.
      origin_ssl_protocols = ["TLSv1.2"]
    }
  }

  # API path pattern routes to ALB
  # /api/*パスのリクエストをALBへルーティングする。キャッシュは無効化しリアルタイムのAPIレスポンスを返す。
  ordered_cache_behavior {
    # (Required) Pattern (for example, images/*.jpg) that specifies which requests to apply the behavior to.
    path_pattern = "/api/*"

    # (Required) Controls which HTTP methods CloudFront processes and forwards to your Amazon S3 bucket or your custom origin.
    allowed_methods = ["DELETE", "GET", "HEAD", "OPTIONS", "PATCH", "POST", "PUT"]

    # (Required) Controls whether CloudFront caches the response to requests using the specified HTTP methods.
    cached_methods = ["GET", "HEAD"]

    # (Required) Value of ID for the origin that you want CloudFront to route requests to.
    target_origin_id = "alb-backend"

    # (Required) Use this element to specify the protocol that users can use to access the files in the origin. One of allow-all, https-only, or redirect-to-https.
    viewer_protocol_policy = "redirect-to-https"

    # (Optional) Minimum amount of time that you want objects to stay in CloudFront caches before CloudFront queries your origin.
    min_ttl = 0

    # (Optional) Default amount of time (in seconds) that an object is in a CloudFront cache.
    default_ttl = 0

    # (Optional) Maximum amount of time (in seconds) that an object is in a CloudFront cache.
    max_ttl = 0

    # (Optional) Whether you want CloudFront to automatically compress content for web requests that include Accept-Encoding: gzip in the request header.
    compress = false

    forwarded_values {
      # (Required) Whether you want CloudFront to forward query strings to the origin.
      query_string = true

      # (Optional) Headers, if any, that you want CloudFront to vary upon for this cache behavior.
      headers = ["Host", "Origin", "Authorization"]

      cookies {
        # (Required) Whether you want CloudFront to forward cookies to the origin.
        forward = "all"
      }
    }
  }

  # Default cache behavior serves frontend from S3
  # デフォルトのキャッシュ動作。S3からフロントエンド静的ファイルを配信しgzip圧縮で転送量を削減する。
  default_cache_behavior {
    # (Required) Controls which HTTP methods CloudFront processes and forwards to your Amazon S3 bucket or your custom origin.
    allowed_methods = ["GET", "HEAD"]

    # (Required) Controls whether CloudFront caches the response to requests using the specified HTTP methods.
    cached_methods = ["GET", "HEAD"]

    # (Required) Value of ID for the origin that you want CloudFront to route requests to.
    target_origin_id = "s3-frontend"

    # (Required) Use this element to specify the protocol that users can use to access the files in the origin.
    viewer_protocol_policy = "redirect-to-https"

    # (Optional) Whether you want CloudFront to automatically compress content.
    compress = true

    forwarded_values {
      # (Required) Whether you want CloudFront to forward query strings to the origin.
      query_string = false

      cookies {
        # (Required) Whether you want CloudFront to forward cookies to the origin.
        forward = "none"
      }
    }
  }

  # SPA support: serve index.html for 403/404 so client-side routing works
  # SPAルーティング対応。S3上にファイルが存在しない場合もindex.htmlを返しクライアントサイドルーティングを有効にする。
  custom_error_response {
    error_code         = 403
    response_code      = 200
    response_page_path = "/index.html"
  }

  custom_error_response {
    error_code         = 404
    response_code      = 200
    response_page_path = "/index.html"
  }

  restrictions {
    geo_restriction {
      # (Required) Method that you want to use to restrict distribution of your content by country. Valid values are none, whitelist, or blacklist.
      restriction_type = "none"
    }
  }

  # カスタムドメイン使用時はACM証明書を設定。未設定時はCloudFrontデフォルト証明書を使用。
  dynamic "viewer_certificate" {
    for_each = local.enable_custom_domain ? [1] : []
    content {
      # (Optional) ARN of the AWS Certificate Manager certificate.
      acm_certificate_arn = aws_acm_certificate_validation.this[0].certificate_arn

      # (Optional) Specifies how you want CloudFront to serve HTTPS requests.
      ssl_support_method = "sni-only"

      # (Optional) Minimum version of the SSL protocol that you want CloudFront to use for HTTPS connections.
      minimum_protocol_version = "TLSv1.2_2021"
    }
  }

  dynamic "viewer_certificate" {
    for_each = local.enable_custom_domain ? [] : [1]
    content {
      cloudfront_default_certificate = true
    }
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
