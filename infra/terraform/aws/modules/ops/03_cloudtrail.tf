# [CloudTrail]
# Manages AWS CloudTrail for API call logging and auditing.
# AWSアカウントのAPI操作ログを記録するCloudTrailを設定する。セキュリティ監査・インシデント調査に必須の証跡。
#
# NOTE: data "aws_caller_identity" "current" is defined in shared/data_common.tf (symlinked by terragrunt).
# アカウントIDの取得にはdata_common.tfのdata sourceを使用する。

locals {
  cloudtrail = {
    name = var.cloudtrail.use_name_short_for_resource_name ? var.cloudtrail.name_short : "${var.common.prefix}${var.cloudtrail.resource_prefix}${var.cloudtrail.name_short}${var.common.suffix}"
  }
  cloudtrail_s3_bucket = {
    name = var.cloudtrail.s3_bucket.use_name_short_for_resource_name ? var.cloudtrail.s3_bucket.name_short : "${var.common.prefix}${var.cloudtrail.s3_bucket.resource_prefix}${var.cloudtrail.s3_bucket.name_short}${var.common.suffix}"
  }
}

# [S3 Bucket]
# Creates an S3 bucket for storing CloudTrail log files.
# CloudTrailのログファイルを保存するS3バケットを作成する。
resource "aws_s3_bucket" "cloudtrail" {
  # refs: https://registry.terraform.io/providers/hashicorp/aws/latest/docs/resources/s3_bucket
  count = !var.is_test ? 1 : 0 # Skip creation during tests / テスト時には作成しない

  # (Optional, Forces new resource) The name of the bucket.
  bucket = local.cloudtrail_s3_bucket.name

  # (Optional) A boolean that indicates all objects should be deleted from the bucket when the bucket is destroyed.
  force_destroy = lookup(
    var.cloudtrail.s3_bucket.force_destroy,
    var.common.env == "prod" ? "prod" : "non-prod",
    true
  )

  # (Optional) A map of tags to assign to the bucket.
  tags = {
    Name      = local.cloudtrail_s3_bucket.name
    NameShort = var.cloudtrail.s3_bucket.name_short
  }

  lifecycle {
    ignore_changes = [
      tags["CreatedAt"],
      tags["CreatedDate"]
    ]
  }
}

# [S3 Bucket Versioning]
# Enables versioning on the CloudTrail S3 bucket for log file protection.
# CloudTrail S3バケットのバージョニングを有効にし、ログファイルの改ざん・誤削除を防止する。
resource "aws_s3_bucket_versioning" "cloudtrail" {
  # refs: https://registry.terraform.io/providers/hashicorp/aws/latest/docs/resources/s3_bucket_versioning
  count = !var.is_test ? 1 : 0 # Skip creation during tests / テスト時には作成しない

  # (Required) The name of the S3 bucket.
  bucket = aws_s3_bucket.cloudtrail[0].id

  versioning_configuration {
    # (Required) The versioning state of the bucket. Valid values: Enabled, Suspended, or Disabled.
    status = "Enabled"
  }
}

# [S3 Bucket Server-Side Encryption]
# Enables default server-side encryption on the CloudTrail S3 bucket.
# CloudTrail S3バケットのデフォルトサーバーサイド暗号化を有効にする。
resource "aws_s3_bucket_server_side_encryption_configuration" "cloudtrail" {
  # refs: https://registry.terraform.io/providers/hashicorp/aws/latest/docs/resources/s3_bucket_server_side_encryption_configuration
  count = !var.is_test ? 1 : 0 # Skip creation during tests / テスト時には作成しない

  # (Required) The name of the S3 bucket.
  bucket = aws_s3_bucket.cloudtrail[0].id

  rule {
    apply_server_side_encryption_by_default {
      # (Required) The server-side encryption algorithm to use.
      sse_algorithm = "AES256"
    }
    # (Optional) Whether Amazon S3 should use an S3 Bucket Key with server-side encryption using KMS (SSE-KMS).
    bucket_key_enabled = false
  }
}

# [S3 Bucket Public Access Block]
# Blocks all public access to the CloudTrail S3 bucket.
# CloudTrail S3バケットへの全パブリックアクセスをブロックする。ログデータの外部公開を防止する。
resource "aws_s3_bucket_public_access_block" "cloudtrail" {
  # refs: https://registry.terraform.io/providers/hashicorp/aws/latest/docs/resources/s3_bucket_public_access_block
  count = !var.is_test ? 1 : 0 # Skip creation during tests / テスト時には作成しない

  # (Required) S3 Bucket to which this Public Access Block configuration should be applied.
  bucket = aws_s3_bucket.cloudtrail[0].id

  # (Optional) Whether Amazon S3 should block public ACLs for this bucket.
  block_public_acls = true

  # (Optional) Whether Amazon S3 should block public bucket policies for this bucket.
  block_public_policy = true

  # (Optional) Whether Amazon S3 should ignore public ACLs for this bucket.
  ignore_public_acls = true

  # (Optional) Whether Amazon S3 should restrict public bucket policies for this bucket.
  restrict_public_buckets = true
}

# Generates the S3 bucket policy for CloudTrail log delivery.
# CloudTrailのログ配信を許可するS3バケットポリシーを生成する。
data "aws_iam_policy_document" "cloudtrail_s3" {
  # refs: https://registry.terraform.io/providers/hashicorp/aws/latest/docs/data-sources/iam_policy_document

  # Allow CloudTrail to check the bucket ACL
  # CloudTrailがバケットACLを確認することを許可する
  statement {
    sid    = "AWSCloudTrailAclCheck"
    effect = "Allow"
    principals {
      type        = "Service"
      identifiers = ["cloudtrail.amazonaws.com"]
    }
    actions   = ["s3:GetBucketAcl"]
    resources = ["arn:aws:s3:::${local.cloudtrail_s3_bucket.name}"]
  }

  # Allow CloudTrail to write log files to the bucket
  # CloudTrailがバケットにログファイルを書き込むことを許可する
  statement {
    sid    = "AWSCloudTrailWrite"
    effect = "Allow"
    principals {
      type        = "Service"
      identifiers = ["cloudtrail.amazonaws.com"]
    }
    actions   = ["s3:PutObject"]
    resources = ["arn:aws:s3:::${local.cloudtrail_s3_bucket.name}/${var.cloudtrail.s3_key_prefix}/AWSLogs/${data.aws_caller_identity.current.account_id}/*"]
    condition {
      test     = "StringEquals"
      variable = "s3:x-amz-acl"
      values   = ["bucket-owner-full-control"]
    }
  }

  # Deny non-HTTPS access to enforce TLS
  # TLSを強制するため非HTTPS接続を拒否する
  statement {
    sid    = "DenyInsecureTransport"
    effect = "Deny"
    principals {
      type        = "*"
      identifiers = ["*"]
    }
    actions   = ["s3:*"]
    resources = [
      "arn:aws:s3:::${local.cloudtrail_s3_bucket.name}",
      "arn:aws:s3:::${local.cloudtrail_s3_bucket.name}/*",
    ]
    condition {
      test     = "Bool"
      variable = "aws:SecureTransport"
      values   = ["false"]
    }
  }
}

# [S3 Bucket Policy]
# Attaches the bucket policy for CloudTrail log delivery.
# CloudTrailログ配信用のバケットポリシーをアタッチする。
resource "aws_s3_bucket_policy" "cloudtrail" {
  # refs: https://registry.terraform.io/providers/hashicorp/aws/latest/docs/resources/s3_bucket_policy
  count = !var.is_test ? 1 : 0 # Skip creation during tests / テスト時には作成しない

  # (Required) The name of the bucket to which to apply the policy.
  bucket = aws_s3_bucket.cloudtrail[0].id

  # (Required) The text of the policy.
  policy = data.aws_iam_policy_document.cloudtrail_s3.json
}

# [CloudTrail]
# Creates the CloudTrail trail for API call logging.
# API操作ログを記録するCloudTrail証跡を作成する。全リージョン対応、ログ検証有効、S3バケットに保存する。
resource "aws_cloudtrail" "this" {
  # refs: https://registry.terraform.io/providers/hashicorp/aws/latest/docs/resources/cloudtrail
  count      = !var.is_test ? 1 : 0 # Skip creation during tests / テスト時には作成しない
  depends_on = [aws_s3_bucket_policy.cloudtrail]

  # (Required) Name of the trail.
  name = local.cloudtrail.name

  # (Required) Name of the S3 bucket designated for publishing log files.
  s3_bucket_name = aws_s3_bucket.cloudtrail[0].id

  # (Optional) S3 key prefix that follows the name of the bucket designated for log file delivery.
  s3_key_prefix = var.cloudtrail.s3_key_prefix

  # (Optional) Whether the trail is created in the current region or in all regions. Defaults to false.
  is_multi_region_trail = var.cloudtrail.is_multi_region_trail

  # (Optional) Whether log file integrity validation is enabled. Defaults to false.
  enable_log_file_validation = var.cloudtrail.enable_log_file_validation

  # (Optional) Whether the trail is publishing events from global services such as IAM. Defaults to true.
  include_global_service_events = var.cloudtrail.include_global_service_events

  # (Optional) Whether the trail is an AWS Organizations trail. Defaults to false.
  is_organization_trail = false

  # (Optional) Controls logging activation. Defaults to true.
  enable_logging = true

  # (Optional) Map of tags to assign to the trail.
  tags = {
    Name      = local.cloudtrail.name
    NameShort = var.cloudtrail.name_short
  }

  lifecycle {
    ignore_changes = [
      tags["CreatedAt"],
      tags["CreatedDate"]
    ]
  }
}
