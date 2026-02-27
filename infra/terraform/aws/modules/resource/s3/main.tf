# Following script was used to create symlinks for variable*.tf files in resource modules
# scripts/bash/terraform/symlink_variable_tf_files_to_resource_modules.sh

locals {
  buckets = [
    for bucket in var.s3.buckets : merge(bucket, {
      name = bucket.use_name_short_for_resource_name ? bucket.name_short : "${var.common.prefix}${bucket.resource_prefix}${bucket.name_short}${var.common.suffix}"
      # Determine which bucket policies to apply based on the bucket's name pattern:
      # - If var.s3[*].policies is explicitly set: use the user-specified policies
      # - If the bucket name contains "alb" or "nlb": use ELB-specific policy set (allowing ELB service account log delivery)
      # - If the bucket name contains "tfstate": use tfstate-specific policy set (stricter access controls for state files)
      # - Otherwise: use the default policy set (standard security policies)
      policies = (
        bucket.policies != null ?
        bucket.policies :
        can(regex(".*(alb|nlb).*", bucket.name_short)) ?
        var.s3.policy_sets.elb :
        can(regex(".*(tfstate).*", bucket.name_short)) ?
        var.s3.policy_sets.tfstate :
        var.s3.policy_sets.default
      )
    })
  ]
}

# [S3 (Simple Storage)]
# Provides an S3 bucket resource for general-purpose object storage.
# S3バケットを作成する。用途に応じたポリシーセットが自動的に適用され、暗号化・バージョニング・アクセスログ等のセキュリティ設定を管理する。
resource "aws_s3_bucket" "this" {
  # refs: https://registry.terraform.io/providers/hashicorp/aws/latest/docs/resources/s3_bucket
  for_each = { for bucket in local.buckets : bucket.name_short => bucket }

  # (Optional, Forces new resource) Name of the bucket. If omitted, Terraform will assign a random, unique name. Must be lowercase and no more than 63 characters long.
  bucket = each.value.name

  # (Optional, Default: false) Boolean that indicates all objects (including any locked objects) should be deleted from the bucket when the bucket is destroyed so that the bucket can be destroyed without error. Objects are not recoverable.
  # Use environment-aware lookup - production buckets should NOT be force-destroyed to prevent accidental data loss, while non-production buckets can be force-destroyed for easier cleanup.
  # 環境に応じた設定を参照する。本番環境ではデータ損失防止のためforce_destroyを無効化し、非本番環境ではクリーンアップを容易にするため有効化する。
  force_destroy = lookup(each.value.force_destroy, var.common.env == "prod" ? "prod" : "non-prod", false)

  # (Optional, Forces new resource) Indicates whether this bucket has an Object Lock configuration enabled. Valid values: true or false.
  # Object Lock is disabled as it is not required for these buckets. Object Lock prevents object deletion and is typically used for compliance (WORM) requirements.
  # Object Lockはコンプライアンス(WORM)要件向けの機能であり、現在のバケットには不要なため無効化する。
  object_lock_enabled = false

  # (Optional) A map of tags to assign to the bucket.
  tags = {
    Name      = each.value.name
    NameShort = each.value.name_short
  }

  lifecycle {
    ignore_changes = [
      tags["CreatedAt"],
      tags["CreatedDate"]
    ]
  }

  timeouts {
    create = each.value.timeouts[var.common.env == "prod" ? "prod" : "non-prod"].create
    update = each.value.timeouts[var.common.env == "prod" ? "prod" : "non-prod"].update
    delete = each.value.timeouts[var.common.env == "prod" ? "prod" : "non-prod"].delete
  }
}

# Provides a resource for controlling versioning on an S3 bucket.
# オブジェクトの誤削除を防止するためバージョニングを有効化する。全バケットで常に有効。
resource "aws_s3_bucket_versioning" "this" {
  # refs: https://registry.terraform.io/providers/hashicorp/aws/latest/docs/resources/s3_bucket_versioning
  depends_on = [aws_s3_bucket.this]
  for_each   = { for bucket in local.buckets : bucket.name_short => bucket }

  # (Required, Forces new resource) Name of the S3 bucket.
  bucket = aws_s3_bucket.this[each.value.name_short].id

  # (Required) Configuration block for the versioning parameters.
  versioning_configuration {
    # (Required) Versioning state of the bucket. Valid values: Enabled, Suspended, or Disabled.
    # Versioning is always enabled to protect against accidental deletions and allow object recovery.
    # オブジェクトの誤削除からの復旧を可能にするため、バージョニングは常に有効化する。
    status = "Enabled"
  }
}

# Provides a resource for managing S3 bucket default server-side encryption configuration.
# バケットの保存時暗号化を設定する。AWS Managed Key(SSE-KMS)を使用し、ELBログバケットのみAES256を使用する。
# Using AWS Managed Key (SSE-KMS) instead of Customer Managed Key (CMK); fine-grained KMS control is not required.
# AWS Managed Keyでは出来なくてCustomer Managed Keyでは出来るKMSの細かい制御を必要とする要件が無い為、Risk Acceptedとする
# trivy:ignore:AVD-AWS-0132
resource "aws_s3_bucket_server_side_encryption_configuration" "this" {
  # refs: https://registry.terraform.io/providers/hashicorp/aws/latest/docs/resources/s3_bucket_server_side_encryption_configuration
  depends_on = [aws_s3_bucket.this]
  for_each   = { for bucket in local.buckets : bucket.name_short => bucket }

  # (Required, Forces new resource) ID (name) of the bucket.
  bucket = aws_s3_bucket.this[each.value.name_short].id

  # (Required) Set of server-side encryption configuration rules. Currently, only a single rule is supported.
  rule {
    # (Optional) Single object for configuring default server-side encryption settings.
    apply_server_side_encryption_by_default {
      # (Optional) AWS KMS master key ID used for the SSE-KMS encryption. Only applicable when sse_algorithm is set to aws:kms. Defaults to aws/s3 if omitted.
      # Using the default AWS managed key (aws/s3) - no custom KMS key is needed.
      # デフォルトのAWS管理キー(aws/s3)を使用する。カスタムKMSキーは不要。
      kms_master_key_id = null
      # (Required) Server-side encryption algorithm to use. Valid values: AES256, aws:kms, aws:kms:dsse.
      # ELB access logs only support SSE-S3 (AES256) encryption, so buckets containing ALB/NLB logs must use AES256. All other buckets use aws:kms for stronger KMS-based encryption.
      # ELBアクセスログはSSE-S3(AES256)のみ対応するため、ALB/NLBログバケットにはAES256を適用し、それ以外にはaws:kmsを使用する。
      # refs: https://docs.aws.amazon.com/elasticloadbalancing/latest/application/enable-access-logging.html
      sse_algorithm = can(regex(".*(alb|nlb).*", each.value.name_short)) ? "AES256" : "aws:kms"
    }
    # (Optional) Whether or not to use Amazon S3 Bucket Keys for SSE-KMS.
    # Enabled to reduce the number of requests to AWS KMS, lowering costs when using SSE-KMS encryption.
    # SSE-KMS使用時のKMSリクエスト数を削減しコストを抑えるため、Bucket Keysを有効化する。
    bucket_key_enabled = true
  }
}

# Manages S3 bucket-level Public Access Block configuration.
# バケットへのパブリックアクセスを全面的にブロックする。ACL・ポリシー両方で公開を防止する。
resource "aws_s3_bucket_public_access_block" "this" {
  # refs: https://registry.terraform.io/providers/hashicorp/aws/latest/docs/resources/s3_bucket_public_access_block
  depends_on = [aws_s3_bucket.this]
  for_each   = { for bucket in local.buckets : bucket.name_short => bucket }

  # (Required) S3 Bucket to which this Public Access Block configuration should be applied.
  bucket = aws_s3_bucket.this[each.value.name_short].id

  # (Optional, Default: false) Whether Amazon S3 should block public ACLs for this bucket. When enabled, PUT Bucket ACL and PUT Object ACL calls will fail if the specified ACL allows public access.
  # All four public access block settings are enabled as a security best practice to prevent any public exposure of bucket contents.
  # セキュリティベストプラクティスとして4つ全てのパブリックアクセスブロック設定を有効化し、バケット内容の公開を防止する。
  block_public_acls = true

  # (Optional, Default: false) Whether Amazon S3 should block public bucket policies for this bucket. When enabled, S3 will reject calls to PUT Bucket policy if the specified bucket policy allows public access.
  block_public_policy = true

  # (Optional, Default: false) Whether Amazon S3 should ignore public ACLs for this bucket and any objects that it contains. When enabled, S3 will ignore all public ACLs on this bucket.
  ignore_public_acls = true

  # (Optional, Default: false) Whether Amazon S3 should restrict public bucket policies for this bucket. When enabled, only the bucket owner and AWS Services can access this bucket if the bucket has a public policy.
  restrict_public_buckets = true
}

# Provides an S3 bucket logging resource for server access logging.
# バケットへのアクセスログを専用のログバケットに保存する。パーティション分割でAthenaクエリの効率化に対応。
resource "aws_s3_bucket_logging" "this" {
  # refs: https://registry.terraform.io/providers/hashicorp/aws/latest/docs/resources/s3_bucket_logging
  depends_on = [aws_s3_bucket.this]
  for_each   = { for bucket in local.buckets : bucket.name_short => bucket }

  # (Required, Forces new resource) Name of the bucket.
  bucket = aws_s3_bucket.this[each.value.name_short].id

  # (Required) Name of the bucket where you want Amazon S3 to store server access log files.
  # Logs are stored in a dedicated log bucket identified by the access_log configuration to centralize log management.
  # access_log設定で指定された専用ログバケットにログを集約保存する。
  target_bucket = "${var.common.prefix}${each.value.access_log.bucket.resource_prefix}${each.value.access_log.bucket.name_short}${var.common.suffix}"

  # (Required) Prefix for all log object keys.
  target_prefix = each.value.access_log.prefix

  # (Optional) Configuration block for Amazon S3 key format for log objects.
  # refs: https://docs.aws.amazon.com/AWSCloudFormation/latest/UserGuide/aws-properties-s3-bucket-targetobjectkeyformat.html
  target_object_key_format {
    # (Optional) Partitioned S3 key for log objects. Conflicts with simple_prefix.
    # Using partitioned prefix over simple prefix to enable better log organization and more efficient querying with tools like Athena.
    # パーティション分割によりログの整理とAthena等での効率的なクエリを実現する。
    partitioned_prefix {
      # (Required) Specifies the partition date source for the partitioned prefix. Valid values: EventTime, DeliveryTime.
      partition_date_source = each.value.access_log.partition_date_source
    }
  }
}

# Provides an S3 bucket lifecycle configuration resource for automatic object management.
# ログバケットのオブジェクトに有効期限を設定し、古いログを自動削除する。ストレージコストの最適化とデータ保持ポリシーの適用。
resource "aws_s3_bucket_lifecycle_configuration" "log" {
  # refs: https://registry.terraform.io/providers/hashicorp/aws/latest/docs/resources/s3_bucket_lifecycle_configuration
  depends_on = [aws_s3_bucket.this, aws_s3_bucket_versioning.this]
  for_each = {
    for bucket in local.buckets : bucket.name_short => bucket
    # Lifecycle rules are only applied to log-purpose buckets. Non-log buckets (e.g., tfstate, application data) have different retention requirements and should not have automatic expiration.
    # ライフサイクルルールはログ用途のバケットのみに適用する。tfstateやアプリケーションデータ等は異なる保持要件があるため自動削除の対象外。
    if contains(["log"], bucket.usecase)
  }

  # (Required) Name of the source S3 bucket you want Amazon S3 to monitor.
  bucket = aws_s3_bucket.this[each.value.name_short].id

  # (Required) List of configuration blocks describing the rules managing the replication.
  # Rule 1: Expire log objects and noncurrent versions after a configurable number of days
  rule {
    # (Required) Unique identifier for the rule. The value cannot be longer than 255 characters.
    id = "Expire"
    # (Required) Whether the rule is currently being applied. Valid values: Enabled or Disabled.
    status = "Enabled"
    # (Optional) Configuration block used to identify objects that a Lifecycle Rule applies to.
    filter {
      # (Optional) Prefix identifying one or more objects to which the rule applies. Empty string applies to all objects.
      prefix = ""
    }

    # (Optional) Configuration block that specifies the expiration for the lifecycle of the object in the form of date, days, and/or expired_object_delete_marker.
    expiration {
      # (Optional) Lifetime, in days, of the objects that are subject to the rule. The value must be a non-zero positive integer.
      days = each.value.access_log.lifecycle.expiration.days
    }

    # (Optional) Configuration block that specifies when noncurrent object versions expire.
    noncurrent_version_expiration {
      # (Required) Number of days an object is noncurrent before Amazon S3 can perform the associated action.
      noncurrent_days = each.value.access_log.lifecycle.expiration.noncurrent_days
    }
  }

  # Rule 2: Clean up delete markers and abort incomplete multipart uploads.
  # This rule handles housekeeping - removing orphaned delete markers and aborting incomplete multipart uploads to free storage and prevent cost accumulation.
  # 不要な削除マーカーの除去と不完全なマルチパートアップロードの中断により、ストレージの解放とコスト削減を行う。
  rule {
    # (Required) Unique identifier for the rule. The value cannot be longer than 255 characters.
    id = "Delete"
    # (Required) Whether the rule is currently being applied. Valid values: Enabled or Disabled.
    status = "Enabled"
    # (Optional) Configuration block used to identify objects that a Lifecycle Rule applies to.
    filter {
      # (Optional) Prefix identifying one or more objects to which the rule applies. Empty string applies to all objects.
      prefix = ""
    }

    # (Optional) Configuration block that specifies the expiration for the lifecycle of the object.
    expiration {
      # (Optional, Conflicts with date and days) Indicates whether Amazon S3 will remove a delete marker with no noncurrent versions.
      # Enabled to automatically clean up orphaned delete markers that serve no purpose after all noncurrent versions have expired.
      # 全ての非現行バージョンが期限切れ後、不要な削除マーカーを自動的にクリーンアップする。
      expired_object_delete_marker = true
    }

    # (Optional) Configuration block that specifies the days since the initiation of an incomplete multipart upload that Amazon S3 will wait before permanently removing all parts of the upload.
    abort_incomplete_multipart_upload {
      # (Required) Number of days after which Amazon S3 aborts an incomplete multipart upload.
      days_after_initiation = each.value.access_log.lifecycle.delete.days_after_initiation
    }
  }
}

# Provides a resource to manage S3 Bucket Ownership Controls.
# バケット内オブジェクトの所有権制御を設定する。BucketOwnerEnforcedでACLを無効化し、バケットポリシーのみでアクセス制御する。
resource "aws_s3_bucket_ownership_controls" "this" {
  # refs: https://registry.terraform.io/providers/hashicorp/aws/latest/docs/resources/s3_bucket_ownership_controls
  depends_on = [
    aws_s3_bucket.this,
    aws_s3_bucket_policy.this,
    aws_s3_bucket_public_access_block.this
  ]

  for_each = { for bucket in local.buckets : bucket.name_short => bucket }

  # (Required) Name of the bucket that you want to associate this access point with.
  bucket = aws_s3_bucket.this[each.value.name_short].id

  # (Required) Configuration block(s) with Ownership Controls rules.
  rule {
    # (Required) Object ownership. Valid values: BucketOwnerPreferred, ObjectWriter, BucketOwnerEnforced.
    # - BucketOwnerPreferred: Objects change ownership to bucket owner with bucket-owner-full-control ACL.
    # - ObjectWriter: Uploading account owns object with bucket-owner-full-control ACL.
    # - BucketOwnerEnforced: Bucket owner automatically owns all objects; ACLs no longer affect permissions.
    object_ownership = each.value.ownership.object_ownership
  }
}

# [IAM (Identity & Access Management)]
# The following IAM policy documents define a modular set of security policies for S3 buckets.
# S3バケット用のセキュリティポリシーをモジュール形式で定義する。バケットの用途(ログ、tfstate等)に応じて必要なポリシーを選択的に適用できる。

# Generates an IAM policy document that denies all S3 operations over non-TLS connections.
# TLS通信以外のアクセスを全拒否するポリシーを生成する。転送中のデータを常に暗号化する。
data "aws_iam_policy_document" "deny_insecure_transport" {
  # refs: https://registry.terraform.io/providers/hashicorp/aws/latest/docs/data-sources/iam_policy_document
  depends_on = [aws_s3_bucket.this]

  for_each = { for bucket in local.buckets : bucket.name_short => bucket }

  statement {
    # Deny all S3 operations over non-TLS connections to ensure data in transit is always encrypted.
    # 転送中のデータを常に暗号化するため、TLS通信以外のアクセスを拒否する。
    sid     = "DenyInsecureTransport"
    effect  = "Deny"
    actions = ["s3:*"]
    resources = [
      aws_s3_bucket.this[each.value.name_short].arn,
      "${aws_s3_bucket.this[each.value.name_short].arn}/*"
    ]

    principals {
      identifiers = ["*"]
      type        = "*"
    }

    condition {
      test     = "Bool"
      variable = "aws:SecureTransport"
      values   = ["false"]
    }
  }
}

# Generates an IAM policy document that denies requests using TLS versions below 1.2.
# TLS 1.2未満の古いプロトコルによるアクセスを拒否するポリシーを生成する。
data "aws_iam_policy_document" "deny_outdated_tls" {
  # refs: https://registry.terraform.io/providers/hashicorp/aws/latest/docs/data-sources/iam_policy_document
  depends_on = [aws_s3_bucket.this]
  for_each   = { for bucket in local.buckets : bucket.name_short => bucket }

  statement {
    # Deny requests using TLS versions below 1.2 as they have known security vulnerabilities. TLS 1.0 and 1.1 are deprecated.
    # TLS 1.2未満のアクセスを拒否する。TLS 1.0と1.1は既知の脆弱性があり非推奨。
    sid     = "DenyOutdatedTLS"
    effect  = "Deny"
    actions = ["s3:*"]
    resources = [
      aws_s3_bucket.this[each.value.name_short].arn,
      "${aws_s3_bucket.this[each.value.name_short].arn}/*"
    ]

    principals {
      identifiers = ["*"]
      type        = "*"
    }

    condition {
      test     = "NumericLessThan"
      variable = "s3:TlsVersion"
      values   = ["1.2"]
    }
  }
}

# Generates an IAM policy document that denies PutObject requests without server-side encryption headers.
# 暗号化ヘッダーなしのオブジェクトアップロードを拒否するポリシーを生成する。
data "aws_iam_policy_document" "deny_unencrypted_object_uploads" {
  # refs: https://registry.terraform.io/providers/hashicorp/aws/latest/docs/data-sources/iam_policy_document
  depends_on = [aws_s3_bucket.this]
  for_each   = { for bucket in local.buckets : bucket.name_short => bucket }

  statement {
    # Deny PutObject requests that do not include a server-side encryption header, ensuring all uploaded objects are encrypted at rest.
    # 暗号化ヘッダーなしのオブジェクトアップロードを拒否し、バケットのデフォルト暗号化がバイパスされた場合でも保存時暗号化を保証する。
    sid       = "DenyUnencryptedObjectUploads"
    effect    = "Deny"
    actions   = ["s3:PutObject"]
    resources = ["${aws_s3_bucket.this[each.value.name_short].arn}/*"]

    principals {
      identifiers = ["*"]
      type        = "*"
    }

    condition {
      test     = "Null"
      variable = "s3:x-amz-server-side-encryption"
      values   = ["true"]
    }
  }
}

# Generates an IAM policy document that restricts encryption to aws:kms and AES256 only.
# KMSとAES256以外の暗号化方式(SSE-C等)を拒否するポリシーを生成する。
data "aws_iam_policy_document" "deny_incorrect_encryption_headers" {
  # refs: https://registry.terraform.io/providers/hashicorp/aws/latest/docs/data-sources/iam_policy_document
  depends_on = [aws_s3_bucket.this]
  for_each   = { for bucket in local.buckets : bucket.name_short => bucket }

  statement {
    # Only allow aws:kms and AES256 encryption algorithms. This prevents the use of other encryption methods (e.g., SSE-C) that may not meet security standards.
    # aws:kmsとAES256のみ許可し、SSE-C等の組織のセキュリティ基準を満たさない暗号化方式を拒否する。
    sid       = "DenyIncorrectEncryptionHeaders"
    effect    = "Deny"
    actions   = ["s3:PutObject"]
    resources = ["${aws_s3_bucket.this[each.value.name_short].arn}/*"]

    principals {
      identifiers = ["*"]
      type        = "*"
    }

    condition {
      test     = "StringNotEquals"
      variable = "s3:x-amz-server-side-encryption"
      values   = ["aws:kms", "AES256"]
    }
  }
}

# Retrieves the ARN of the AWS managed S3 KMS key for use in bucket policies.
# バケットポリシーで使用するAWS管理S3 KMSキーのARNを取得する。
data "aws_kms_key" "aws_managed_s3" {
  # refs: https://registry.terraform.io/providers/hashicorp/aws/latest/docs/data-sources/kms_key
  # Retrieve the ARN of the AWS managed S3 KMS key (alias/aws/s3) to use in bucket policies that restrict which KMS key can be used for server-side encryption.
  # バケットポリシーでSSE-KMSに使用可能なキーを制限するため、AWS管理S3 KMSキーのARNを取得する。
  key_id = "alias/aws/s3"
}

# Generates an IAM policy document that only allows the AWS Managed Key (aws/s3) for SSE-KMS encryption.
# AWS Managed Key以外のKMSキーによるSSE-KMS暗号化を拒否するポリシーを生成する。
data "aws_iam_policy_document" "deny_incorrect_kms_key_sse" {
  # refs: https://registry.terraform.io/providers/hashicorp/aws/latest/docs/data-sources/iam_policy_document
  depends_on = [aws_s3_bucket.this, data.aws_kms_key.aws_managed_s3]
  for_each   = { for bucket in local.buckets : bucket.name_short => bucket }

  statement {
    # Only allow the AWS Managed Key (aws/s3) for SSE-KMS encryption. This prevents usage of custom KMS keys that may not follow key management policies.
    # AWS Managed Key(aws/s3)以外のKMSキーによるSSE-KMS暗号化を拒否し、組織のキー管理ポリシーを強制する。
    sid       = "DenyIncorrectKMSKeySSE"
    effect    = "Deny"
    actions   = ["s3:PutObject"]
    resources = ["${aws_s3_bucket.this[each.value.name_short].arn}/*"]

    principals {
      identifiers = ["*"]
      type        = "*"
    }

    condition {
      test     = "StringNotEquals"
      variable = "s3:x-amz-server-side-encryption-aws-kms-key-id"
      values   = [data.aws_kms_key.aws_managed_s3.arn]
    }
  }
}

# The following policy documents grant permissions for S3 server access logging and AWS service log delivery.
# S3アクセスログとAWSサービスログ(VPC Flow Logs等)はそれぞれ異なるサービスプリンシパルを使用するため、個別のポリシーが必要。
# refs:
# - https://docs.aws.amazon.com/AmazonS3/latest/userguide/object-ownership-migrating-acls-prerequisites.html#object-ownership-server-access-logs
# - https://docs.aws.amazon.com/AmazonS3/latest/userguide/enable-server-access-logging.html#grant-log-delivery-permissions-general
# Generates an IAM policy document allowing the S3 logging service principal to write access logs.
# S3サーバーアクセスログの書き込みをlogging.s3.amazonaws.comサービスプリンシパルに許可するポリシーを生成する。
data "aws_iam_policy_document" "allow_logging_s3_amazonaws_com" {
  # refs: https://registry.terraform.io/providers/hashicorp/aws/latest/docs/data-sources/iam_policy_document
  depends_on = [aws_s3_bucket.this]
  for_each   = { for bucket in local.buckets : bucket.name_short => bucket }

  # S3 Server Access Logging permissions
  # S3 Server Access Loggingの権限
  statement {
    # Allow the S3 logging service principal to write log objects to the bucket. The SourceArn and SourceAccount conditions prevent confused deputy attacks.
    # logging.s3.amazonaws.comにバケットへのログの書き込みを許可する。SourceArnとSourceAccount条件で混乱した代理問題を防止する。
    sid       = "AllowLoggingS3AmazonAWSComWrite"
    effect    = "Allow"
    actions   = ["s3:PutObject"]
    resources = ["${aws_s3_bucket.this[each.value.name_short].arn}/*"]

    principals {
      identifiers = ["logging.s3.amazonaws.com"]
      type        = "Service"
    }

    condition {
      test     = "ForAnyValue:ArnLike"
      variable = "aws:SourceArn"
      values   = [aws_s3_bucket.this[each.value.name_short].arn]
    }

    condition {
      test     = "ForAnyValue:StringEquals"
      variable = "aws:SourceAccount"
      values   = [local.common.aws_account_id]
    }
  }

  statement {
    # Allow the S3 logging service to read the bucket ACL to verify it has write permissions.
    # logging.s3.amazonaws.comにバケットACLの取得を許可する。書き込み権限の確認に必要。
    sid       = "AllowLoggingS3AmazonAWSComRead"
    effect    = "Allow"
    actions   = ["s3:GetBucketAcl"]
    resources = [aws_s3_bucket.this[each.value.name_short].arn]

    principals {
      identifiers = ["logging.s3.amazonaws.com"]
      type        = "Service"
    }
  }
}

# Generates an IAM policy document allowing AWS service log delivery (VPC Flow Logs, WAF logs).
# VPC Flow LogsやWAFログ等のAWSサービスログ配信をdelivery.logs.amazonaws.comに許可するポリシーを生成する。
data "aws_iam_policy_document" "allow_delivery_logs_amazonaws_com" {
  # refs: https://registry.terraform.io/providers/hashicorp/aws/latest/docs/data-sources/iam_policy_document
  depends_on = [aws_s3_bucket.this]
  for_each   = { for bucket in local.buckets : bucket.name_short => bucket }

  # Log delivery permissions
  # ログ転送の権限
  statement {
    # Allow the AWS log delivery service to write log objects with bucket-owner-full-control ACL to ensure the bucket owner retains full control.
    # delivery.logs.amazonaws.comにバケットオーナーの完全制御ACL付きでログの書き込みを許可する。
    sid       = "AllowDeliveryLogsAmazonAWSComWrite"
    effect    = "Allow"
    actions   = ["s3:PutObject"]
    resources = ["${aws_s3_bucket.this[each.value.name_short].arn}/*"]

    principals {
      identifiers = ["delivery.logs.amazonaws.com"]
      type        = "Service"
    }

    condition {
      test     = "StringEquals"
      variable = "s3:x-amz-acl"
      values   = ["bucket-owner-full-control"]
    }
  }

  statement {
    # Allow the log delivery service to read the bucket ACL and list bucket contents to verify permissions before attempting log delivery.
    # delivery.logs.amazonaws.comにバケットACLとバケット一覧の取得を許可する。ログ配信前の権限確認に必要。
    sid       = "AllowDeliveryLogsAmazonAWSComRead"
    effect    = "Allow"
    actions   = ["s3:GetBucketAcl", "s3:ListBucket"]
    resources = [aws_s3_bucket.this[each.value.name_short].arn]

    principals {
      identifiers = ["delivery.logs.amazonaws.com"]
      type        = "Service"
    }
  }
}

# ELB access logging requires region-specific bucket policies based on region age.
# ELBアクセスログは2022年8月以前のリージョンではリージョン別サービスアカウントID、以降のリージョンでは統一サービスプリンシパルを使用する。
# refs: https://github.com/terraform-aws-modules/terraform-aws-s3-bucket/
locals {
  # List of AWS regions where permissions should be granted to the specified Elastic Load Balancing account ID
  # refs: https://docs.aws.amazon.com/elasticloadbalancing/latest/application/enable-access-logging.html#attach-bucket-policy
  elb_service_accounts = {
    # Only the regions allowed by the AWS Configuration Standard are enabled: us-east-1, us-west-2, eu-west-1, ap-northeast-1.
    # AWS Configuration Standardで許可されたリージョンのみ有効化している。
    us-east-1 = "127311923021"
    # us-east-2      = "033677994240"
    # us-west-1      = "027434742980"
    us-west-2 = "797873946194"
    # af-south-1     = "098369216593"
    # ap-east-1      = "754344448648"
    # ap-south-1     = "718504428378"
    ap-northeast-1 = "582318560864"
    # ap-northeast-2 = "600734575887"
    # ap-northeast-3 = "383597477331"
    # ap-southeast-1 = "114774131450"
    # ap-southeast-2 = "783225319266"
    # ap-southeast-3 = "589379963580"
    # ca-central-1   = "985666609251"
    # eu-central-1   = "054676820928"
    eu-west-1 = "156460612806"
    # eu-west-2      = "652711504416"
    # eu-west-3      = "009996457667"
    # eu-south-1     = "635631232127"
    # eu-north-1     = "897822967062"
    # me-south-1     = "076674570225"
    # sa-east-1      = "507241528517"
    # us-gov-west-1  = "048591011584"
    # us-gov-east-1  = "190560391635"
    # cn-north-1     = "638102146993"
    # cn-northwest-1 = "037604701340"
  }
}

# Generates an IAM policy document allowing ELB service accounts to write access logs.
# ELBサービスアカウントにアクセスログの書き込みを許可するポリシーを生成する。リージョンの新旧両方に対応。
data "aws_iam_policy_document" "allow_elb_service_account" {
  # refs: https://registry.terraform.io/providers/hashicorp/aws/latest/docs/data-sources/iam_policy_document
  depends_on = [aws_s3_bucket.this]
  for_each   = { for bucket in local.buckets : bucket.name_short => bucket }

  # Policy for AWS Regions created before August 2022 - these regions use regional ELB service account IDs rather than a unified service principal.
  # 2022年8月以前に作成されたリージョン用ポリシー。統一サービスプリンシパルではなくリージョン別のELBサービスアカウントIDを使用する。
  dynamic "statement" {
    for_each = local.elb_service_accounts

    content {
      sid       = "AllowELBServiceAccount${replace(title(statement.key), "-", "")}Write"
      effect    = "Allow"
      actions   = ["s3:PutObject"]
      resources = ["${aws_s3_bucket.this[each.value.name_short].arn}/*"]

      principals {
        identifiers = ["arn:aws:iam::${statement.value}:root"]
        type        = "AWS"
      }
    }
  }

  # Policy for AWS Regions created after August 2022 - these newer regions use a unified service principal.
  # 2022年8月以降に作成されたリージョン用ポリシー。統一サービスプリンシパル(logdelivery.elasticloadbalancing.amazonaws.com)を使用する。
  statement {
    sid       = "AllowLogDeliveryElasticLoadBalancingAmazonAWSComWrite"
    effect    = "Allow"
    actions   = ["s3:PutObject"]
    resources = ["${aws_s3_bucket.this[each.value.name_short].arn}/*"]

    principals {
      identifiers = ["logdelivery.elasticloadbalancing.amazonaws.com"]
      type        = "Service"
    }
  }

  statement {
    sid       = "AllowLogDeliveryElasticLoadBalancingAmazonAWSComRead"
    effect    = "Allow"
    actions   = ["s3:GetBucketAcl", "s3:ListBucket"]
    resources = [aws_s3_bucket.this[each.value.name_short].arn]

    principals {
      identifiers = ["logdelivery.elasticloadbalancing.amazonaws.com"]
      type        = "Service"
    }
  }
}

# [S3 (Simple Storage)]
# Attaches a bucket policy resource to an S3 bucket, dynamically assembled from individual security policies.
# 個別のセキュリティポリシーを動的に組み合わせてバケットポリシーを生成する。バケットの用途(ログ、tfstate等)に応じて適用するポリシーが異なる。
resource "aws_s3_bucket_policy" "this" {
  # refs: https://registry.terraform.io/providers/hashicorp/aws/latest/docs/resources/s3_bucket_policy
  depends_on = [
    aws_s3_bucket.this,
    data.aws_iam_policy_document.deny_outdated_tls,
    data.aws_iam_policy_document.deny_insecure_transport,
    data.aws_iam_policy_document.deny_unencrypted_object_uploads,
    data.aws_iam_policy_document.deny_incorrect_encryption_headers,
    data.aws_iam_policy_document.deny_incorrect_kms_key_sse,
    data.aws_iam_policy_document.allow_logging_s3_amazonaws_com,
    data.aws_iam_policy_document.allow_delivery_logs_amazonaws_com,
    data.aws_iam_policy_document.allow_elb_service_account
  ]

  for_each = { for bucket in local.buckets : bucket.name_short => bucket }

  # (Required) Name of the bucket to which to apply the policy.
  bucket = aws_s3_bucket.this[each.value.name_short].id

  # (Required) Text of the policy. Although this is a bucket policy rather than an IAM policy, the aws_iam_policy_document data source may be used, so long as it specifies a principal. Bucket policies are limited to 20 KB in size.
  # Policies are conditionally included based on each bucket's policies list. The flatten + filter pattern allows each bucket to have a tailored set of security policies.
  # バケットのpoliciesリストに基づいてポリシーを条件付きで組み込む。flatten+filterパターンにより、各バケットに適したセキュリティポリシーセットを構成する。
  policy = jsonencode({
    "Version" = "2012-10-17"
    "Statement" = [for policy in flatten([
      contains(each.value.policies, "deny_outdated_tls") ? jsondecode(data.aws_iam_policy_document.deny_outdated_tls[each.value.name_short].json).Statement : null,
      contains(each.value.policies, "deny_insecure_transport") ? jsondecode(data.aws_iam_policy_document.deny_insecure_transport[each.value.name_short].json).Statement : null,
      contains(each.value.policies, "deny_unencrypted_object_uploads") ? jsondecode(data.aws_iam_policy_document.deny_unencrypted_object_uploads[each.value.name_short].json).Statement : null,
      contains(each.value.policies, "deny_incorrect_encryption_headers") ? jsondecode(data.aws_iam_policy_document.deny_incorrect_encryption_headers[each.value.name_short].json).Statement : null,
      contains(each.value.policies, "deny_incorrect_kms_key_sse") ? jsondecode(data.aws_iam_policy_document.deny_incorrect_kms_key_sse[each.value.name_short].json).Statement : null,
      contains(each.value.policies, "allow_logging_s3_amazonaws_com") ? jsondecode(data.aws_iam_policy_document.allow_logging_s3_amazonaws_com[each.value.name_short].json).Statement : null,
      contains(each.value.policies, "allow_delivery_logs_amazonaws_com") ? jsondecode(data.aws_iam_policy_document.allow_delivery_logs_amazonaws_com[each.value.name_short].json).Statement : null,
      contains(each.value.policies, "allow_elb_service_account") ? jsondecode(data.aws_iam_policy_document.allow_elb_service_account[each.value.name_short].json).Statement : null
    ]) : policy if policy != null]
  })
}

# ============================================================================
# The following resources are commented out as there is no current use case.
# Uncomment and add corresponding variables as needed.
# 以下のリソースは現時点でユースケースがないためコメントアウト。
# 必要に応じてコメントを外し、対応するvariableを追加して使用してください。
# ============================================================================

# [S3 (Simple Storage)]
# Provides an S3 Object Lock configuration resource for WORM (Write Once Read Many) protection.
# S3オブジェクトロックを設定し、指定期間中のオブジェクト削除・上書きを防止する。コンプライアンス要件への対応に使用する。
# refs: https://registry.terraform.io/providers/hashicorp/aws/latest/docs/resources/s3_bucket_object_lock_configuration
# Purpose: Enable WORM protection for regulatory compliance (e.g., financial data retention requirements).
# 用途: 金融データ保持等の規制要件でオブジェクトの不変性を保証する必要がある場合に使用する。
# Commented out: Object Lock requires bucket-level enablement at creation time; current buckets do not require WORM.
# コメントアウト理由: オブジェクトロックはバケット作成時に有効化が必要。現時点のバケットにはWORM保護は不要。
#
# resource "aws_s3_bucket_object_lock_configuration" "this" {
#   # refs: https://registry.terraform.io/providers/hashicorp/aws/latest/docs/resources/s3_bucket_object_lock_configuration
#
#   # (Required, Forces new resource) Name of the bucket.
#   bucket = aws_s3_bucket.this[each.key].id
#
#   # (Required) Configuration block for specifying the Object Lock rule.
#   rule {
#     default_retention {
#       # (Required) Default Object Lock retention mode. Valid values: COMPLIANCE, GOVERNANCE.
#       mode = "COMPLIANCE"
#       # (Optional) Number of days for retention.
#       days = 365
#     }
#   }
# }

# [S3 (Simple Storage)]
# Provides an S3 bucket notification resource for event-driven processing.
# S3バケットのイベント(オブジェクト作成・削除等)をLambda、SQS、SNSに通知する。イベント駆動型処理のトリガーとして使用。
# refs: https://registry.terraform.io/providers/hashicorp/aws/latest/docs/resources/s3_bucket_notification
# Purpose: Trigger Lambda functions, SQS queues, or SNS topics on S3 object events.
# 用途: オブジェクトのアップロードや削除をトリガーにLambda関数やSQSキューを起動する場合に使用する。
# Commented out: No event-driven processing is currently needed for the managed S3 buckets.
# コメントアウト理由: 現時点では管理対象のS3バケットにイベント駆動処理は不要。
#
# resource "aws_s3_bucket_notification" "this" {
#   # refs: https://registry.terraform.io/providers/hashicorp/aws/latest/docs/resources/s3_bucket_notification
#
#   # (Required) Name of the bucket for notification configuration.
#   bucket = aws_s3_bucket.this[each.key].id
#
#   # (Optional) Notification configuration to Lambda function.
#   lambda_function {
#     # (Required) Lambda function ARN.
#     lambda_function_arn = var.lambda_function_arn
#     # (Required) Event for which to send notifications.
#     events = ["s3:ObjectCreated:*"]
#   }
# }

# [S3 (Simple Storage)]
# Provides an S3 bucket replication configuration for cross-region data redundancy.
# S3バケットのクロスリージョンレプリケーションを設定する。DR対策やデータの地理的冗長性の確保に使用する。
# refs: https://registry.terraform.io/providers/hashicorp/aws/latest/docs/resources/s3_bucket_replication_configuration
# Purpose: Enable cross-region replication for disaster recovery or compliance with data residency requirements.
# 用途: DR対策やデータ所在地要件への準拠のためにリージョン間でオブジェクトを自動複製する場合に使用する。
# Commented out: Current buckets do not require cross-region replication.
# コメントアウト理由: 現時点のバケットにはクロスリージョンレプリケーションは不要。
#
# resource "aws_s3_bucket_replication_configuration" "this" {
#   # refs: https://registry.terraform.io/providers/hashicorp/aws/latest/docs/resources/s3_bucket_replication_configuration
#
#   # (Required) Name of the source S3 bucket.
#   bucket = aws_s3_bucket.this[each.key].id
#
#   # (Required) ARN of the IAM role for S3 to assume when replicating.
#   role = var.replication_role_arn
#
#   rule {
#     # (Required) Unique identifier for the rule (max 255 characters).
#     id     = "replicate-all"
#     status = "Enabled"
#
#     destination {
#       # (Required) ARN of the destination bucket.
#       bucket = var.destination_bucket_arn
#     }
#   }
# }
