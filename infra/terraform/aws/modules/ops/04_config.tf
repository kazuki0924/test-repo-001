# [AWS Config]
# Manages AWS Config for continuous configuration recording and compliance monitoring.
# AWSリソースの構成変更を継続的に記録し、コンプライアンス監視を行うAWS Configを設定する。
#
# NOTE: data "aws_caller_identity" "current" is defined in shared/data_common.tf (symlinked by terragrunt).
# アカウントIDの取得にはdata_common.tfのdata sourceを使用する。

locals {
  config_s3_bucket = {
    name = var.config.s3_bucket.use_name_short_for_resource_name ? var.config.s3_bucket.name_short : "${var.common.prefix}${var.config.s3_bucket.resource_prefix}${var.config.s3_bucket.name_short}${var.common.suffix}"
  }
  config_iam_role = {
    name = var.config.iam_role.use_name_short_for_resource_name ? var.config.iam_role.name_short : "${var.common.prefix}${var.config.iam_role.resource_prefix}${var.config.iam_role.name_short}${var.common.suffix}"
  }
}

# [S3 Bucket]
# Creates an S3 bucket for storing AWS Config configuration history and snapshots.
# AWS Configの構成履歴とスナップショットを保存するS3バケットを作成する。
resource "aws_s3_bucket" "config" {
  # refs: https://registry.terraform.io/providers/hashicorp/aws/latest/docs/resources/s3_bucket
  count = !var.is_test ? 1 : 0 # Skip creation during tests / テスト時には作成しない

  # (Optional, Forces new resource) The name of the bucket.
  bucket = local.config_s3_bucket.name

  # (Optional) A boolean that indicates all objects should be deleted from the bucket when the bucket is destroyed.
  force_destroy = lookup(
    var.config.s3_bucket.force_destroy,
    var.common.env == "prod" ? "prod" : "non-prod",
    true
  )

  # (Optional) A map of tags to assign to the bucket.
  tags = {
    Name      = local.config_s3_bucket.name
    NameShort = var.config.s3_bucket.name_short
  }

  lifecycle {
    ignore_changes = [
      tags["CreatedAt"],
      tags["CreatedDate"]
    ]
  }
}

# [S3 Bucket Versioning]
# Enables versioning on the Config S3 bucket for configuration history protection.
# Config S3バケットのバージョニングを有効にし、構成履歴の保護を行う。
resource "aws_s3_bucket_versioning" "config" {
  # refs: https://registry.terraform.io/providers/hashicorp/aws/latest/docs/resources/s3_bucket_versioning
  count = !var.is_test ? 1 : 0 # Skip creation during tests / テスト時には作成しない

  # (Required) The name of the S3 bucket.
  bucket = aws_s3_bucket.config[0].id

  versioning_configuration {
    # (Required) The versioning state of the bucket.
    status = "Enabled"
  }
}

# [S3 Bucket Server-Side Encryption]
# Enables default server-side encryption on the Config S3 bucket.
# Config S3バケットのデフォルトサーバーサイド暗号化を有効にする。
resource "aws_s3_bucket_server_side_encryption_configuration" "config" {
  # refs: https://registry.terraform.io/providers/hashicorp/aws/latest/docs/resources/s3_bucket_server_side_encryption_configuration
  count = !var.is_test ? 1 : 0 # Skip creation during tests / テスト時には作成しない

  # (Required) The name of the S3 bucket.
  bucket = aws_s3_bucket.config[0].id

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
# Blocks all public access to the Config S3 bucket.
# Config S3バケットへの全パブリックアクセスをブロックする。
resource "aws_s3_bucket_public_access_block" "config" {
  # refs: https://registry.terraform.io/providers/hashicorp/aws/latest/docs/resources/s3_bucket_public_access_block
  count = !var.is_test ? 1 : 0 # Skip creation during tests / テスト時には作成しない

  # (Required) S3 Bucket to which this Public Access Block configuration should be applied.
  bucket = aws_s3_bucket.config[0].id

  # (Optional) Whether Amazon S3 should block public ACLs for this bucket.
  block_public_acls = true

  # (Optional) Whether Amazon S3 should block public bucket policies for this bucket.
  block_public_policy = true

  # (Optional) Whether Amazon S3 should ignore public ACLs for this bucket.
  ignore_public_acls = true

  # (Optional) Whether Amazon S3 should restrict public bucket policies for this bucket.
  restrict_public_buckets = true
}

# Generates the S3 bucket policy for AWS Config delivery.
# AWS Configの配信を許可するS3バケットポリシーを生成する。
data "aws_iam_policy_document" "config_s3" {
  # refs: https://registry.terraform.io/providers/hashicorp/aws/latest/docs/data-sources/iam_policy_document

  # Allow Config to check the bucket ACL
  # Configがバケットのアクセス権限を確認することを許可する
  statement {
    sid    = "AWSConfigBucketPermissionsCheck"
    effect = "Allow"
    principals {
      type        = "Service"
      identifiers = ["config.amazonaws.com"]
    }
    actions   = ["s3:GetBucketAcl"]
    resources = ["arn:aws:s3:::${local.config_s3_bucket.name}"]
  }

  # Allow Config to verify bucket ownership
  # ConfigがバケットのListバケット権限を確認することを許可する
  statement {
    sid    = "AWSConfigBucketExistenceCheck"
    effect = "Allow"
    principals {
      type        = "Service"
      identifiers = ["config.amazonaws.com"]
    }
    actions   = ["s3:ListBucket"]
    resources = ["arn:aws:s3:::${local.config_s3_bucket.name}"]
  }

  # Allow Config to write configuration snapshots and history
  # Configが構成スナップショットと履歴をバケットに書き込むことを許可する
  statement {
    sid    = "AWSConfigBucketDelivery"
    effect = "Allow"
    principals {
      type        = "Service"
      identifiers = ["config.amazonaws.com"]
    }
    actions   = ["s3:PutObject"]
    resources = ["arn:aws:s3:::${local.config_s3_bucket.name}/AWSLogs/${data.aws_caller_identity.current.account_id}/Config/*"]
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
      "arn:aws:s3:::${local.config_s3_bucket.name}",
      "arn:aws:s3:::${local.config_s3_bucket.name}/*",
    ]
    condition {
      test     = "Bool"
      variable = "aws:SecureTransport"
      values   = ["false"]
    }
  }
}

# [S3 Bucket Policy]
# Attaches the bucket policy for AWS Config delivery.
# AWS Config配信用のバケットポリシーをアタッチする。
resource "aws_s3_bucket_policy" "config" {
  # refs: https://registry.terraform.io/providers/hashicorp/aws/latest/docs/resources/s3_bucket_policy
  count = !var.is_test ? 1 : 0 # Skip creation during tests / テスト時には作成しない

  # (Required) The name of the bucket to which to apply the policy.
  bucket = aws_s3_bucket.config[0].id

  # (Required) The text of the policy.
  policy = data.aws_iam_policy_document.config_s3.json
}

# Generates the trust policy for the AWS Config IAM role.
# AWS Config用IAMロールの信頼ポリシーを生成する。
data "aws_iam_policy_document" "config_assume_role" {
  # refs: https://registry.terraform.io/providers/hashicorp/aws/latest/docs/data-sources/iam_policy_document

  statement {
    sid     = "AWSConfigAssumeRole"
    effect  = "Allow"
    actions = ["sts:AssumeRole"]

    principals {
      type        = "Service"
      identifiers = ["config.amazonaws.com"]
    }
  }
}

# [IAM Role]
# Creates an IAM role for AWS Config.
# AWS Config用のIAMロールを作成する。Configがリソースの構成情報を読み取り、S3バケットに配信するために必要。
resource "aws_iam_role" "config" {
  # refs: https://registry.terraform.io/providers/hashicorp/aws/latest/docs/resources/iam_role
  count = !var.is_test ? 1 : 0 # Skip creation during tests / テスト時には作成しない

  # (Optional, Forces new resource) Friendly name of the role.
  name = local.config_iam_role.name

  # (Required) Policy that grants an entity permission to assume the role.
  assume_role_policy = data.aws_iam_policy_document.config_assume_role.json

  # (Optional) Key-value mapping of tags for the IAM role.
  tags = {
    Name      = local.config_iam_role.name
    NameShort = var.config.iam_role.name_short
  }

  lifecycle {
    ignore_changes = [
      tags["CreatedAt"],
      tags["CreatedDate"]
    ]
  }
}

# [IAM Role Policy Attachment]
# Attaches the AWS managed Config role policy.
# AWS管理のConfig用ポリシーをアタッチする。リソース構成の読み取りに必要な権限を付与する。
resource "aws_iam_role_policy_attachment" "config" {
  # refs: https://registry.terraform.io/providers/hashicorp/aws/latest/docs/resources/iam_role_policy_attachment
  count = !var.is_test ? 1 : 0 # Skip creation during tests / テスト時には作成しない

  # (Required) The name of the IAM role to which the policy should be applied.
  role = aws_iam_role.config[0].name

  # (Required) The ARN of the policy you want to apply.
  policy_arn = "arn:aws:iam::aws:policy/service-role/AWS_ConfigRole"
}

# Generates the S3 delivery policy for the Config IAM role.
# Config IAMロール用のS3配信ポリシーを生成する。
data "aws_iam_policy_document" "config_s3_delivery" {
  # refs: https://registry.terraform.io/providers/hashicorp/aws/latest/docs/data-sources/iam_policy_document

  statement {
    sid    = "AllowConfigS3Delivery"
    effect = "Allow"
    actions = [
      "s3:PutObject",
      "s3:GetBucketAcl",
    ]
    resources = [
      "arn:aws:s3:::${local.config_s3_bucket.name}",
      "arn:aws:s3:::${local.config_s3_bucket.name}/*",
    ]
  }
}

# [IAM Role Policy]
# Attaches the S3 delivery policy to the Config role.
# Config用IAMロールにS3配信ポリシーをアタッチする。
resource "aws_iam_role_policy" "config_s3_delivery" {
  # refs: https://registry.terraform.io/providers/hashicorp/aws/latest/docs/resources/iam_role_policy
  count = !var.is_test ? 1 : 0 # Skip creation during tests / テスト時には作成しない

  # (Optional) The name of the role policy.
  name = "${local.config_iam_role.name}-s3-delivery"

  # (Required) The name of the IAM role to associate the policy with.
  role = aws_iam_role.config[0].id

  # (Required) The inline policy document.
  policy = data.aws_iam_policy_document.config_s3_delivery.json
}

# [Config Configuration Recorder]
# Creates the AWS Config configuration recorder.
# AWS Config構成レコーダーを作成する。全リソースタイプの構成変更を記録する。
resource "aws_config_configuration_recorder" "this" {
  # refs: https://registry.terraform.io/providers/hashicorp/aws/latest/docs/resources/config_configuration_recorder
  count = !var.is_test ? 1 : 0 # Skip creation during tests / テスト時には作成しない

  # (Optional) The name of the recorder. Defaults to "default".
  name = var.config.recorder_name

  # (Required) Amazon Resource Name (ARN) of the IAM role.
  role_arn = aws_iam_role.config[0].arn

  recording_group {
    # (Optional) Specifies whether AWS Config records configuration changes for every supported type of regional resource. Defaults to true.
    all_supported = var.config.all_supported

    # (Optional) Specifies whether AWS Config includes all supported types of global resources with the resources that it records.
    include_global_resource_types = var.config.include_global_resource_types
  }
}

# [Config Delivery Channel]
# Creates the AWS Config delivery channel for configuration history and snapshots.
# AWS Configの構成履歴とスナップショットの配信チャネルを作成する。
resource "aws_config_delivery_channel" "this" {
  # refs: https://registry.terraform.io/providers/hashicorp/aws/latest/docs/resources/config_delivery_channel
  count      = !var.is_test ? 1 : 0 # Skip creation during tests / テスト時には作成しない
  depends_on = [aws_config_configuration_recorder.this]

  # (Optional) The name of the delivery channel. Defaults to "default".
  name = var.config.delivery_channel_name

  # (Required) The name of the S3 bucket used to store the configuration history.
  s3_bucket_name = aws_s3_bucket.config[0].id

  snapshot_delivery_properties {
    # (Optional) The frequency with which AWS Config recurringly delivers configuration snapshots.
    delivery_frequency = var.config.snapshot_delivery_frequency
  }
}

# [Config Configuration Recorder Status]
# Enables the AWS Config configuration recorder.
# AWS Config構成レコーダーを有効化する。レコーダーと配信チャネルの作成後に有効化する必要がある。
resource "aws_config_configuration_recorder_status" "this" {
  # refs: https://registry.terraform.io/providers/hashicorp/aws/latest/docs/resources/config_configuration_recorder_status
  count      = !var.is_test ? 1 : 0 # Skip creation during tests / テスト時には作成しない
  depends_on = [aws_config_delivery_channel.this]

  # (Required) The name of the recorder.
  name = aws_config_configuration_recorder.this[0].name

  # (Required) Whether the Configuration Recorder should be enabled or disabled.
  is_enabled = true
}
