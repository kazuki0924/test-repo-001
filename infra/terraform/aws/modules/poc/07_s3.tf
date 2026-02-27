# [S3 (Simple Storage)]
# Provides an S3 bucket resource for frontend static assets.
# フロントエンドSPAの静的ファイル(HTML/CSS/JS)をホスティングするS3バケット。CloudFront経由でのみアクセスを許可する。

locals {
  s3_frontend = {
    name = var.s3_frontend.use_name_short_for_resource_name ? var.s3_frontend.name_short : "${var.common.prefix}${var.s3_frontend.resource_prefix}${var.s3_frontend.name_short}${var.common.suffix}"
  }
}

resource "aws_s3_bucket" "frontend" {
  # refs: https://registry.terraform.io/providers/hashicorp/aws/latest/docs/resources/s3_bucket

  # (Optional, Forces new resource) Name of the bucket.
  bucket = local.s3_frontend.name

  # (Optional, Default: false) Boolean that indicates all objects should be deleted from the bucket
  # when the bucket is destroyed so that the bucket can be destroyed without error.
  force_destroy = lookup(
    var.s3_frontend.force_destroy,
    var.common.env == "prod" ? "prod" : "non-prod",
    false
  )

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

# [S3 (Simple Storage)]
# Manages S3 bucket-level Public Access Block configuration.
# S3バケットへのパブリックアクセスを全てブロックする。CloudFront OAC経由のアクセスのみに制限する。
resource "aws_s3_bucket_public_access_block" "frontend" {
  # refs: https://registry.terraform.io/providers/hashicorp/aws/latest/docs/resources/s3_bucket_public_access_block

  # (Required) S3 Bucket to which this Public Access Block configuration should be applied.
  bucket = aws_s3_bucket.frontend.id

  # (Optional) Whether Amazon S3 should block public ACLs for this bucket.
  block_public_acls = true

  # (Optional) Whether Amazon S3 should block public bucket policies for this bucket.
  block_public_policy = true

  # (Optional) Whether Amazon S3 should ignore public ACLs for this bucket.
  ignore_public_acls = true

  # (Optional) Whether Amazon S3 should restrict public bucket policies for this bucket.
  restrict_public_buckets = true
}

# [S3 (Simple Storage)]
# Attaches a policy to an S3 bucket resource.
# CloudFrontディストリビューションからのGetObjectのみを許可するバケットポリシーを設定する。
resource "aws_s3_bucket_policy" "frontend" {
  # refs: https://registry.terraform.io/providers/hashicorp/aws/latest/docs/resources/s3_bucket_policy

  # (Required) Name of the bucket to which to apply the policy.
  bucket = aws_s3_bucket.frontend.id

  # (Required) Text of the policy. Although this is a bucket policy rather than an IAM policy, the aws_iam_policy_document data source may be used.
  policy = jsonencode({
    Version = "2012-10-17"
    Statement = [
      {
        Sid       = "AllowCloudFrontOAC"
        Effect    = "Allow"
        Principal = { Service = "cloudfront.amazonaws.com" }
        Action    = "s3:GetObject"
        Resource  = "${aws_s3_bucket.frontend.arn}/*"
        Condition = {
          StringEquals = {
            "AWS:SourceArn" = aws_cloudfront_distribution.this.arn
          }
        }
      }
    ]
  })

  depends_on = [aws_s3_bucket_public_access_block.frontend]
}
