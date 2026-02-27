# Following script was used to create symlinks for shared tf files in resource modules
# scripts/bash/terraform/symlink_shared_tf_files_to_resource_modules.sh

locals {
  keys = [
    for key in var.kms.keys : merge(key, {
      primary = merge(key.primary, {
        name = key.primary.use_name_short_for_resource_name ? key.primary.name_short : "${var.common.prefix}${key.primary.resource_prefix}${key.primary.name_short}${var.common.suffix}"
      }),
      replica = merge(key.replica, {
        name = key.replica.use_name_short_for_resource_name ? key.replica.name_short : "${var.common.prefix}${key.replica.resource_prefix}${key.replica.name_short}${var.common.suffix}"
      })
    })
  ]
  # KMS keys have a mandatory 7-30 day deletion waiting period; skip creation in tests to avoid slow cleanup.
  # KMSキーは削除に最短7日かかるため、テスト時は作成をスキップしてテストの実行速度とクリーンアップを改善する。
  create_kms = !var.is_test
}

# [KMS (Key Management)]
# Provides a KMS Customer Managed Key for sops encryption with multi-region replication.
# sops暗号化用のCustomer Managed Keyを作成する。環境横断・リージョン横断でのシークレット管理に対応し、IAMロール単位でのアクセス制御が可能。
resource "aws_kms_key" "sops" {
  # refs: https://registry.terraform.io/providers/hashicorp/aws/latest/docs/resources/kms_key
  for_each = {
    for key in local.keys : key.primary.name_short => key
    if local.create_kms
  }

  # (Optional) The description of the key as viewed in AWS console.
  description = "KMS Customer Managed Key for sops managed by terraform"

  # (Optional, Default: ENCRYPT_DECRYPT) Specifies the intended use of the key. Valid values: ENCRYPT_DECRYPT, SIGN_VERIFY, or GENERATE_VERIFY_MAC.
  # ENCRYPT_DECRYPT is appropriate for sops symmetric encryption/decryption use case.
  # sopsの対称暗号化・復号に適したキー用途。
  key_usage = "ENCRYPT_DECRYPT"

  # (Optional, Default: SYMMETRIC_DEFAULT) Specifies whether the key contains a symmetric key or an asymmetric key pair and the algorithms the key supports.
  # SYMMETRIC_DEFAULT (AES-256-GCM) is appropriate for sops symmetric encryption.
  # sopsの対称暗号化に適したAES-256-GCMアルゴリズム。
  customer_master_key_spec = "SYMMETRIC_DEFAULT"

  # (Optional, Default: false) Specifies whether key rotation is enabled. Required if rotation_period_in_days is specified.
  # Key rotation enabled as a security best practice; AWS KMS rotates key material without changing key ID/ARN.
  # セキュリティベストプラクティスとしてキーローテーションを有効化。キーIDとARNは変更されないため既存の暗号化データに影響なし。
  enable_key_rotation = true

  # (Optional, Default: false) Indicates whether the KMS key is a multi-Region (true) or regional (false) key.
  # Multi-region enabled for disaster recovery and cross-region sops operations; cannot be changed once set.
  # DR対策とリージョン横断のsops運用のためマルチリージョンを有効化。一度有効にすると変更不可。
  multi_region = true

  # (Optional) Custom rotation period between 90 and 2560 days inclusive. Requires enable_key_rotation to be true.
  # 365-day rotation period balances security with operational stability.
  # セキュリティ(定期的なキーマテリアルのローテーション)と運用安定性のバランスを取った365日周期。
  rotation_period_in_days = 365

  # (Optional, Default: 30) The waiting period, specified in number of days, between 7 and 30 inclusive. After the waiting period ends, AWS KMS deletes the KMS key.
  # Environment-specific deletion window: shorter for non-prod (faster cleanup), longer for prod (recovery time).
  # 非本番は短い削除待機期間(迅速なクリーンアップ)、本番は長い待機期間(誤削除からの復旧時間を確保)。
  deletion_window_in_days = lookup(each.value.primary.deletion_window_in_days, var.common.env, 30)

  # (Optional, Default: true) Specifies whether the key is enabled. Disabled KMS keys cannot be used in cryptographic operations.
  is_enabled = true

  # (Optional, Default: false) A flag to indicate whether to bypass the key policy lockout safety check.
  # Disabled to maintain the safety check preventing key policies that lock out the account.
  # アカウントをロックアウトするキーポリシーの作成を防止する安全チェックを維持。
  bypass_policy_lockout_safety_check = false

  # (Optional) A map of tags to assign to the object.
  tags = {
    Name           = each.value.primary.name
    NameShort      = each.value.primary.name_short
    Alias          = "alias/${each.value.primary.name}"
    PreventDestroy = true
  }

  lifecycle {
    # prevent_destroy enabled as KMS key deletion is irreversible and would permanently lose access to encrypted data.
    # KMSキーの削除は不可逆であり、このキーで暗号化された全データへのアクセスを永久に失うため、誤削除を防止する。
    prevent_destroy = true
    ignore_changes = [
      tags["CreatedAt"],
      tags["CreatedDate"]
    ]
  }
}

# Provides a KMS alias for human-readable key references in sops configuration and IAM policies.
# sops設定ファイルやIAMポリシーでキーIDやARNの代わりに人間が読めるエイリアス名でキーを参照できるようにする。
resource "aws_kms_alias" "primary" {
  # refs: https://registry.terraform.io/providers/hashicorp/aws/latest/docs/resources/kms_alias
  depends_on = [aws_kms_key.sops]

  for_each = {
    for key in local.keys : key.primary.name_short => key
    if local.create_kms
  }

  # (Optional, Forces new resource) The display name of the alias. The name must start with the word alias followed by a forward slash (alias/).
  name = "alias/${each.value.primary.name_short}"

  # (Required, Forces new resource) Identifier for the key for which the alias is for; can be either an ARN or key_id.
  target_key_id = aws_kms_key.sops[each.key].arn

  lifecycle {
    # prevent_destroy enabled as alias deletion would break sops configurations referencing the key by alias.
    # エイリアス名でキーを参照するsops設定が破損するのを防止するため、誤削除を防止する。
    prevent_destroy = true
  }
}

# Provides a KMS replica key in the secondary region for cross-region sops operations and disaster recovery.
# セカンダリリージョンにレプリカキーを作成する。プライマリと同一キーマテリアルを共有し、リージョン間でのsops暗号化・復号を可能にする。
resource "aws_kms_replica_key" "sops" {
  # refs: https://registry.terraform.io/providers/hashicorp/aws/latest/docs/resources/kms_replica_key
  provider = aws.secondary

  depends_on = [aws_kms_key.sops]

  for_each = {
    for key in local.keys : key.primary.name_short => key
    if local.create_kms && key.replica.deletion_window_in_days != null
  }

  # (Optional) A description of the KMS key.
  description = "Multi-Region Replica Key for sops managed by terraform"

  # (Optional, Default: 30) The waiting period, specified in number of days. After the waiting period ends, AWS KMS deletes the KMS key. Must be between 7 and 30 days, inclusive.
  # Environment-specific deletion window matching the primary key for consistency.
  # プライマリキーと同一の削除待機期間で一貫性を確保。
  deletion_window_in_days = lookup(each.value.replica.deletion_window_in_days, var.common.env, 30)

  # (Required, Forces new resource) The ARN of the multi-Region primary key to replicate. The primary key must be in a different AWS Region of the same AWS Partition.
  primary_key_arn = aws_kms_key.sops[each.key].arn

  # (Optional, Default: true) Specifies whether the replica key is enabled. Disabled KMS keys cannot be used in cryptographic operations.
  enabled = true

  # (Optional, Default: false) A flag to indicate whether to bypass the key policy lockout safety check.
  # Disabled to maintain safety check consistent with the primary key.
  # プライマリキーと同様に安全チェックを維持。
  bypass_policy_lockout_safety_check = false

  # (Optional) A map of tags to assign to the replica key.
  tags = {
    Name           = each.value.replica.name
    NameShort      = each.value.replica.name_short
    Alias          = "alias/${each.value.replica.name}"
    PreventDestroy = true
  }

  lifecycle {
    # prevent_destroy enabled to match primary key protection; losing the replica would break cross-region sops.
    # プライマリキーと同等の保護。レプリカの喪失はリージョン横断のsops運用を破損させる。
    prevent_destroy = true
    ignore_changes = [
      tags["CreatedAt"],
      tags["CreatedDate"]
    ]
  }
}

# Provides a KMS alias for the replica key, enabling consistent key referencing across regions.
# レプリカキー用のエイリアス。同一の命名規則でリージョン間で一貫したキー参照を可能にする。
resource "aws_kms_alias" "replica" {
  # refs: https://registry.terraform.io/providers/hashicorp/aws/latest/docs/resources/kms_alias
  provider = aws.secondary

  depends_on = [aws_kms_replica_key.sops]

  for_each = {
    for key in local.keys : key.primary.name_short => key
    if local.create_kms && key.replica.deletion_window_in_days != null
  }

  # (Optional, Forces new resource) The display name of the alias. The name must start with the word alias followed by a forward slash (alias/).
  name = "alias/${each.value.replica.name_short}"

  # (Required, Forces new resource) Identifier for the key for which the alias is for; can be either an ARN or key_id.
  target_key_id = aws_kms_replica_key.sops[each.key].arn

  lifecycle {
    # prevent_destroy enabled to match the primary alias protection.
    # プライマリエイリアスと同等の誤削除防止。
    prevent_destroy = true
  }
}

# ============================================================================
# The following resources are commented out as there is no current use case.
# Uncomment and add corresponding variables as needed.
# 以下のリソースは現時点でユースケースがないためコメントアウト。
# 必要に応じてコメントを外し、対応するvariableを追加して使用してください。
# ============================================================================

# [KMS (Key Management)]
# Provides a KMS key policy resource for fine-grained access control.
# KMSキーポリシーを設定し、キーの使用権限を特定のIAMロールやサービスに制限する。
# refs: https://registry.terraform.io/providers/hashicorp/aws/latest/docs/resources/kms_key_policy
# Purpose: Define who can administer and use the KMS key with fine-grained IAM conditions.
# 用途: KMSキーの管理者と使用者を明確に分離し、IAM条件でキーの利用範囲を細かく制御する場合に使用する。
# Commented out: Default key policy with account-level access is sufficient for current sops usage.
# コメントアウト理由: 現時点ではアカウントレベルのデフォルトキーポリシーでsopsの利用に十分なため不要。
#
# resource "aws_kms_key_policy" "sops" {
#   # refs: https://registry.terraform.io/providers/hashicorp/aws/latest/docs/resources/kms_key_policy
#
#   # (Required) The ID of the KMS Key to attach the policy.
#   key_id = aws_kms_key.sops[each.key].id
#
#   # (Required) A valid policy JSON document.
#   policy = data.aws_iam_policy_document.kms_key_policy.json
# }

# [KMS (Key Management)]
# Provides a KMS grant resource for temporary key access delegation.
# KMSキーへの一時的なアクセス権をIAMロールやサービスに付与するグラントを作成する。
# refs: https://registry.terraform.io/providers/hashicorp/aws/latest/docs/resources/kms_grant
# Purpose: Delegate temporary key usage to specific IAM principals without modifying the key policy.
# 用途: キーポリシーを変更せずに、特定のIAMプリンシパルに一時的なキー使用権限を委任する場合に使用する。
# Commented out: Grants are not needed when IAM policies provide sufficient access to the key.
# コメントアウト理由: IAMポリシーでキーへのアクセスが十分に制御できている場合は不要。
#
# resource "aws_kms_grant" "sops" {
#   # refs: https://registry.terraform.io/providers/hashicorp/aws/latest/docs/resources/kms_grant
#
#   # (Required) The unique identifier for the customer master key (CMK).
#   key_id = aws_kms_key.sops[each.key].id
#
#   # (Required) The principal that is given permission to perform the operations.
#   grantee_principal = var.grantee_principal_arn
#
#   # (Required) A list of operations that the grant allows.
#   operations = ["Encrypt", "Decrypt", "GenerateDataKey"]
# }
