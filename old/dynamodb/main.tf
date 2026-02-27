# Following script was used to create symlinks for shared tf files in resource modules
# scripts/bash/terraform/symlink_shared_tf_files_to_resource_modules.sh

# [DynamoDB]
# Provides a DynamoDB table resource with on-demand billing and encryption.
# DynamoDBテーブルを作成する。Terraformステートロック等に使用し、オンデマンド課金・暗号化・ポイントインタイムリカバリを有効化する。
resource "aws_dynamodb_table" "this" {
  # refs: https://registry.terraform.io/providers/hashicorp/aws/latest/docs/resources/dynamodb_table
  for_each = {
    for dynamodb in var.dynamodb.tables : dynamodb.name_short => merge(dynamodb, {
      name = dynamodb.use_name_short_for_resource_name ? dynamodb.name_short : "${var.common.prefix}${dynamodb.resource_prefix}${dynamodb.name_short}${var.common.suffix}"
    })
  }

  # (Required) Unique within a region name of the table.
  name = each.value.name

  # (Optional, Default: PROVISIONED) Controls how you are charged for read and write throughput. Valid values: PROVISIONED or PAY_PER_REQUEST.
  # PAY_PER_REQUEST (on-demand) billing avoids manual capacity management; cost-effective for sporadic workloads.
  # Terraformステートロック等の低トラフィック・不定期な使用パターンに適したオンデマンド課金モード。
  billing_mode = "PAY_PER_REQUEST"

  # (Optional, Default: false) Enables deletion protection for table.
  # Deletion protection enabled by default; environment-specific overrides for non-prod flexibility.
  # 誤削除防止のためデフォルトで有効。非本番環境ではテーブル管理を容易にするためオーバーライド可能。
  deletion_protection_enabled = lookup(
    each.value.deletion_protection_enabled, var.common.env == "prod" ? "prod" : "non-prod", true
  )

  # (Required) Attribute to use as the hash (partition) key. Must also be defined as an attribute.
  hash_key = each.value.hash_key

  # (Optional) Attribute to use as the range (sort) key. Must also be defined as an attribute.
  range_key = each.value.range_key

  # (Required) Set of nested attribute definitions. Only required for hash_key and range_key attributes.
  dynamic "attribute" {
    for_each = each.value.attributes

    content {
      # (Required) Name of the attribute.
      name = attribute.value.name
      # (Required) Attribute type. Valid values are S (string), N (number), B (binary).
      type = attribute.value.type
    }
  }

  # (Optional) Describe a GSI for the table; subject to normal limits on number of GSIs, projected attributes, etc.
  dynamic "global_secondary_index" {
    for_each = each.value.global_secondary_index != null ? each.value.global_secondary_index : []

    content {
      # (Required) Name of the index.
      name = global_secondary_index.value.name
      # (Required) ALL projects every attribute, KEYS_ONLY projects only table and index hash/sort keys, INCLUDE projects non_key_attributes.
      projection_type = global_secondary_index.value.projection_type
    }
  }

  # (Optional) Configuration block for TTL.
  dynamic "ttl" {
    for_each = each.value.ttl != null ? [each.value.ttl] : []

    content {
      # (Optional) Name of the table attribute to store the TTL timestamp. Required if enabled is true.
      attribute_name = ttl.value.attribute_name
      # (Optional, Default: false) Whether TTL is enabled.
      enabled = ttl.value.enabled
    }
  }

  # (Optional) Enable point-in-time recovery options.
  point_in_time_recovery {
    # (Required) Whether to enable point-in-time recovery. Takes 10 minutes to enable for new tables. Defaults to false.
    # Enabled to allow table recovery to any point within the last 35 days.
    # 誤書き込みや誤削除に備え、過去35日間の任意の時点にテーブルを復元可能にする。
    enabled = true
  }

  # (Optional) Encryption at rest options. AWS DynamoDB tables are automatically encrypted at rest with an AWS-owned Customer Master Key if not specified.
  server_side_encryption {
    # (Required) Whether to enable encryption at rest using an AWS managed KMS customer master key (CMK).
    # Encryption explicitly enabled using AWS managed key for CloudTrail visibility into key usage.
    # AWS管理キーによる暗号化を明示的に有効化。デフォルトのAWS所有キーと異なりCloudTrailでキー使用状況を追跡可能。
    enabled = true
    # (Optional) ARN of the CMK for AWS KMS encryption. Use only if different from default alias/aws/dynamodb.
    # Using default AWS managed key (aws/dynamodb); fine-grained key policy control is not required.
    # Customer Managed Keyの細かいポリシー制御は不要なため、AWS管理キーで十分。
    kms_key_arn = null # default aws/dynamodb AWS managed key
  }

  # (Optional, Default: STANDARD) Storage class of the table. Valid values are STANDARD and STANDARD_INFREQUENT_ACCESS.
  # Using STANDARD storage class; STANDARD_INFREQUENT_ACCESS is for rarely accessed data requiring rapid access.
  # 頻繁にアクセスされるテーブルのためSTANDARDストレージクラスを使用。
  table_class = "STANDARD"

  # (Optional) A map of tags to populate on the created table.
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

# ============================================================================
# The following resources are commented out as there is no current use case.
# Uncomment and add corresponding variables as needed.
# 以下のリソースは現時点でユースケースがないためコメントアウト。
# 必要に応じてコメントを外し、対応するvariableを追加して使用してください。
# ============================================================================

# [DynamoDB]
# Provides a DynamoDB table replica resource for global tables.
# DynamoDBグローバルテーブルのレプリカを作成する。リージョン間のデータレプリケーションでDR対策と低レイテンシアクセスを実現する。
# refs: https://registry.terraform.io/providers/hashicorp/aws/latest/docs/resources/dynamodb_table_replica
# Purpose: Enable cross-region replication for disaster recovery and low-latency access from multiple regions.
# 用途: DR対策や複数リージョンからの低レイテンシアクセスが必要な場合にリージョン間レプリケーションを有効化する。
# Commented out: Current DynamoDB tables (Terraform state lock) are single-region and do not require replication.
# コメントアウト理由: 現時点のDynamoDBテーブル(Terraformステートロック用)は単一リージョンで十分なため不要。
#
# resource "aws_dynamodb_table_replica" "this" {
#   # refs: https://registry.terraform.io/providers/hashicorp/aws/latest/docs/resources/dynamodb_table_replica
#   provider = aws.secondary
#
#   # (Required) ARN of the main or source DynamoDB table.
#   global_table_arn = aws_dynamodb_table.this[each.key].arn
# }

# [DynamoDB]
# Provides a DynamoDB resource policy for fine-grained access control.
# DynamoDBテーブルにリソースベースポリシーを設定し、クロスアカウントアクセス等の細かいアクセス制御を行う。
# refs: https://registry.terraform.io/providers/hashicorp/aws/latest/docs/resources/dynamodb_resource_policy
# Purpose: Apply resource-based policies for cross-account access or fine-grained access control beyond IAM policies.
# 用途: IAMポリシーだけでは制御できないクロスアカウントアクセスや細かいアクセス制御が必要な場合に使用する。
# Commented out: Current tables are accessed within the same account only.
# コメントアウト理由: 現時点ではテーブルへのアクセスは同一アカウント内のみのため不要。
#
# resource "aws_dynamodb_resource_policy" "this" {
#   # refs: https://registry.terraform.io/providers/hashicorp/aws/latest/docs/resources/dynamodb_resource_policy
#
#   # (Required) The Amazon Resource Name (ARN) of the DynamoDB resource.
#   resource_arn = aws_dynamodb_table.this[each.key].arn
#
#   # (Required) The policy document in JSON format.
#   policy = data.aws_iam_policy_document.dynamodb_policy.json
# }
