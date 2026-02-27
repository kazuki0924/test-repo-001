locals {
  s3_frontend = merge(var.s3_frontend, {
    name = var.s3_frontend.use_name_short_for_resource_name ? var.s3_frontend.name_short : "${var.common.prefix}${var.s3_frontend.resource_prefix}${var.s3_frontend.name_short}${var.common.suffix}"
  })
}

# [S3 (Simple Storage)]
# Provides an S3 bucket resource for hosting frontend static assets.
# フロントエンドの静的アセット(HTML、CSS、JS等)を格納するS3バケット。CloudFront OAC経由でのみアクセス可能。

resource "aws_s3_bucket" "frontend" {
  # refs: https://registry.terraform.io/providers/hashicorp/aws/latest/docs/resources/s3_bucket

  # (Optional, Forces new resource) Name of the bucket. If omitted, Terraform will assign a random, unique name.
  bucket = local.s3_frontend.name

  # (Optional, Default: false) Boolean that indicates all objects should be deleted from the bucket when the bucket is destroyed.
  force_destroy = lookup(var.s3_frontend.force_destroy, var.common.env == "prod" ? "prod" : "non-prod", false)

  # (Optional, Forces new resource) Boolean indicating whether this bucket has an Object Lock configuration enabled.
  object_lock_enabled = false

  # (Optional) A map of tags to assign to the bucket.
  tags = {
    Name      = local.s3_frontend.name
    NameShort = var.s3_frontend.name_short
  }

  lifecycle {
    ignore_changes = [
      tags["CreatedAt"],
      tags["CreatedDate"]
    ]
  }
}

# Provides a resource for controlling versioning on an S3 bucket.
# オブジェクトの誤削除防止のためバージョニングを有効化する。
resource "aws_s3_bucket_versioning" "frontend" {
  # refs: https://registry.terraform.io/providers/hashicorp/aws/latest/docs/resources/s3_bucket_versioning
  depends_on = [aws_s3_bucket.frontend]

  # (Required, Forces new resource) Name of the S3 bucket.
  bucket = aws_s3_bucket.frontend.id

  # (Required) Configuration block for the versioning parameters.
  versioning_configuration {
    # (Required) Versioning state of the bucket. Valid values: Enabled, Suspended, or Disabled.
    status = "Enabled"
  }
}

# Provides a resource for managing S3 bucket default server-side encryption.
# バケットの保存時暗号化を設定する。フロントエンドアセットにはAES256(SSE-S3)を使用。
resource "aws_s3_bucket_server_side_encryption_configuration" "frontend" {
  # refs: https://registry.terraform.io/providers/hashicorp/aws/latest/docs/resources/s3_bucket_server_side_encryption_configuration
  depends_on = [aws_s3_bucket.frontend]

  # (Required, Forces new resource) ID (name) of the bucket.
  bucket = aws_s3_bucket.frontend.id

  # (Required) Set of server-side encryption configuration rules.
  rule {
    # (Optional) Single block for setting server-side encryption by default.
    apply_server_side_encryption_by_default {
      # (Required) Server-side encryption algorithm to use. Valid values: AES256, aws:kms, aws:kms:dsse.
      sse_algorithm = "AES256"
    }
    # (Optional) Whether or not to use Amazon S3 Bucket Keys for SSE-KMS.
    bucket_key_enabled = true
  }
}

# Manages S3 bucket-level Public Access Block configuration.
# バケットへのパブリックアクセスを全面的にブロックする。CloudFront OAC経由のみアクセスを許可する設計。
resource "aws_s3_bucket_public_access_block" "frontend" {
  # refs: https://registry.terraform.io/providers/hashicorp/aws/latest/docs/resources/s3_bucket_public_access_block
  depends_on = [aws_s3_bucket.frontend]

  # (Required) S3 Bucket to which this Public Access Block configuration should be applied.
  bucket = aws_s3_bucket.frontend.id

  # (Optional, Default: false) Whether Amazon S3 should block public ACLs for this bucket.
  block_public_acls = true

  # (Optional, Default: false) Whether Amazon S3 should block public bucket policies for this bucket.
  block_public_policy = true

  # (Optional, Default: false) Whether Amazon S3 should ignore public ACLs for this bucket.
  ignore_public_acls = true

  # (Optional, Default: false) Whether Amazon S3 should restrict public bucket policies for this bucket.
  restrict_public_buckets = true
}

# Attaches a bucket policy to allow access from CloudFront OAC only.
# CloudFront OACのサービスプリンシパルからのGetObjectのみを許可するバケットポリシー。
resource "aws_s3_bucket_policy" "frontend" {
  # refs: https://registry.terraform.io/providers/hashicorp/aws/latest/docs/resources/s3_bucket_policy
  depends_on = [
    aws_s3_bucket.frontend,
    aws_s3_bucket_public_access_block.frontend,
    aws_cloudfront_distribution.this
  ]

  # (Required) Name of the bucket to which to apply the policy.
  bucket = aws_s3_bucket.frontend.id

  # (Required) Text of the policy.
  policy = jsonencode({
    Version = "2012-10-17"
    Statement = [
      {
        Sid    = "AllowCloudFrontServicePrincipal"
        Effect = "Allow"
        Principal = {
          Service = "cloudfront.amazonaws.com"
        }
        Action   = "s3:GetObject"
        Resource = "${aws_s3_bucket.frontend.arn}/*"
        Condition = {
          StringEquals = {
            "AWS:SourceArn" = aws_cloudfront_distribution.this.arn
          }
        }
      }
    ]
  })
}
