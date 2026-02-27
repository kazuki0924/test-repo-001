# Module-specific variable definitions for the "ops" module
# opsモジュール固有のvariable定義
#
# This file is automatically symlinked to the ops infra module and its root module
# when running terragrunt commands (e.g., `terragrunt run plan --all`).
# Changes to this file are reflected in the ops module only. Do not manually copy — symlinks
# are created by terragrunt hooks in root.hcl.
#
# Note: This file is NOT symlinked to resource modules (modules/resource/*/).
# Variables needed by resource modules must be defined in variables_aws.tf instead.
#
# 当ファイルはterragruntコマンド実行時(e.g. `terragrunt run plan --all`)にopsのinfra moduleと
# root moduleにsymbolic linkが自動作成されるため、手動でコピーして用意する必要はありません。
# オリジナルのファイルの変更がops moduleに自動的に反映されます。
#
# 注意: 当ファイルはresource module(modules/resource/*/)にはsymlinkされません。
# resource moduleで使用する変数はvariables_aws.tfに定義してください。

variable "iam_password_policy" {
  description = "IAM account password policy / IAMアカウントパスワードポリシー"
  sensitive   = false
  nullable    = false

  type = object({
    # (Optional) Minimum length to require for user passwords.
    # パスワードの最小文字数。CISベンチマーク推奨は14文字以上。
    minimum_password_length = optional(number, 14)
    # (Optional) Whether to require lowercase characters for user passwords.
    # パスワードに小文字を必須にするかどうか。
    require_lowercase_characters = optional(bool, true)
    # (Optional) Whether to require uppercase characters for user passwords.
    # パスワードに大文字を必須にするかどうか。
    require_uppercase_characters = optional(bool, true)
    # (Optional) Whether to require numbers for user passwords.
    # パスワードに数字を必須にするかどうか。
    require_numbers = optional(bool, true)
    # (Optional) Whether to require symbols for user passwords.
    # パスワードに記号を必須にするかどうか。
    require_symbols = optional(bool, true)
    # (Optional) Whether to allow users to change their own password.
    # ユーザー自身によるパスワード変更を許可するかどうか。
    allow_users_to_change_password = optional(bool, true)
    # (Optional) The number of days that an user password is valid. Set 0 for no expiration.
    # パスワードの有効日数。0の場合は無期限。CISベンチマーク推奨は90日以内。
    max_password_age = optional(number, 90)
    # (Optional) The number of previous passwords that users are prevented from reusing.
    # 再利用を禁止する過去パスワードの世代数。CISベンチマーク推奨は24世代。
    password_reuse_prevention = optional(number, 24)
    # (Optional) Whether users are prevented from setting a new password after their password has expired.
    # パスワード期限切れ後に管理者リセットを強制するかどうか。
    hard_expiry = optional(bool, false)
  })

  validation {
    condition     = var.iam_password_policy.minimum_password_length >= 8
    error_message = "iam_password_policy.minimum_password_lengthは8以上を指定してください(CISベンチマーク推奨: 14以上)"
  }

  validation {
    condition     = var.iam_password_policy.password_reuse_prevention >= 0 && var.iam_password_policy.password_reuse_prevention <= 24
    error_message = "iam_password_policy.password_reuse_preventionは0〜24の範囲で指定してください"
  }

  default = {}
}

variable "iam_mfa" {
  description = "MFA enforcement configuration / MFA強制設定"
  sensitive   = false
  nullable    = false

  type = object({
    resource_prefix = optional(string, "iam-group-")
    # (Optional) Name of the IAM group that enforces MFA.
    # MFA強制ポリシーを適用するIAMグループ名。全IAMユーザーをこのグループに所属させる。
    name_short = optional(string, "mfa-enforced")
    # (Optional) When true, use name_short directly as the AWS resource name.
    # trueの場合、name_shortをそのままリソース名として使用する。
    use_name_short_for_resource_name = optional(bool, false)
  })

  default = {}
}

variable "cloudtrail" {
  description = "AWS CloudTrail configuration / CloudTrail設定"
  sensitive   = false
  nullable    = false

  type = object({
    resource_prefix = optional(string, "cloudtrail-")
    name_short      = optional(string, "main")
    # (Optional) When true, use name_short directly as the AWS resource name.
    # trueの場合、name_shortをそのままリソース名として使用する。
    use_name_short_for_resource_name = optional(bool, false)
    # (Optional) Whether the trail is created in all regions.
    # 全リージョンで証跡を有効にするかどうか。CISベンチマーク推奨はtrue。
    is_multi_region_trail = optional(bool, true)
    # (Optional) Whether log file integrity validation is enabled.
    # ログファイルの整合性検証を有効にするかどうか。改ざん検知に必要。
    enable_log_file_validation = optional(bool, true)
    # (Optional) Whether the trail is publishing events from global services such as IAM.
    # IAMなどのグローバルサービスのイベントを記録するかどうか。
    include_global_service_events = optional(bool, true)
    # (Optional) S3 key prefix for log file delivery.
    # S3バケット内のログファイルのプレフィックス。
    s3_key_prefix = optional(string, "cloudtrail")
    # S3 bucket configuration for CloudTrail logs.
    # CloudTrailログ保存用S3バケットの設定。
    s3_bucket = optional(object({
      resource_prefix = optional(string, "s3-")
      name_short      = optional(string, "cloudtrail")
      # (Optional) When true, use name_short directly as the AWS resource name.
      # trueの場合、name_shortをそのままリソース名として使用する。
      use_name_short_for_resource_name = optional(bool, false)
      force_destroy = optional(object({
        non-prod = optional(bool, true)
        prod     = optional(bool, false)
      }), {})
    }), {})
  })

  default = {}
}

variable "config" {
  description = "AWS Config configuration / AWS Config設定"
  sensitive   = false
  nullable    = false

  type = object({
    # (Optional) The name of the recorder. Defaults to "default".
    # レコーダー名。AWSの制限により1アカウント1リージョンに1つのみ。
    recorder_name = optional(string, "default")
    # (Optional) Whether to record all supported resource types.
    # 全サポート対象のリソースタイプを記録するかどうか。
    all_supported = optional(bool, true)
    # (Optional) Whether to include global resource types in recordings.
    # IAMなどのグローバルリソースを記録に含めるかどうか。
    include_global_resource_types = optional(bool, true)
    # (Optional) The name of the delivery channel. Defaults to "default".
    # 配信チャネル名。レコーダー名と同様にデフォルトは"default"。
    delivery_channel_name = optional(string, "default")
    # (Optional) The frequency with which AWS Config delivers configuration snapshots.
    # 構成スナップショットの配信頻度。
    snapshot_delivery_frequency = optional(string, "TwentyFour_Hours")
    # S3 bucket configuration for Config logs.
    # Configログ保存用S3バケットの設定。
    s3_bucket = optional(object({
      resource_prefix = optional(string, "s3-")
      name_short      = optional(string, "config")
      # (Optional) When true, use name_short directly as the AWS resource name.
      # trueの場合、name_shortをそのままリソース名として使用する。
      use_name_short_for_resource_name = optional(bool, false)
      force_destroy = optional(object({
        non-prod = optional(bool, true)
        prod     = optional(bool, false)
      }), {})
    }), {})
    # IAM role configuration for AWS Config.
    # AWS Config用IAMロールの設定。
    iam_role = optional(object({
      resource_prefix = optional(string, "iam-role-")
      name_short      = optional(string, "config")
      # (Optional) When true, use name_short directly as the AWS resource name.
      # trueの場合、name_shortをそのままリソース名として使用する。
      use_name_short_for_resource_name = optional(bool, false)
    }), {})
  })

  validation {
    condition = contains([
      "One_Hour",
      "Three_Hours",
      "Six_Hours",
      "Twelve_Hours",
      "TwentyFour_Hours",
    ], var.config.snapshot_delivery_frequency)
    error_message = "config.snapshot_delivery_frequencyは次のいずれかを指定してください: One_Hour, Three_Hours, Six_Hours, Twelve_Hours, TwentyFour_Hours"
  }

  default = {}
}

variable "guardduty" {
  description = "Amazon GuardDuty configuration / GuardDuty設定"
  sensitive   = false
  nullable    = false

  type = object({
    # (Optional) Enable monitoring and feedback reporting. Defaults to true.
    # GuardDutyの脅威検知を有効にするかどうか。falseにすると一時停止状態になる。
    enable = optional(bool, true)
    # (Optional) Specifies the frequency of notifications for finding occurrences.
    # 検出結果の通知頻度。FIFTEEN_MINUTES, ONE_HOUR, SIX_HOURS から選択。
    finding_publishing_frequency = optional(string, "FIFTEEN_MINUTES")
    # SNS topic configuration for GuardDuty finding notifications.
    # GuardDuty検出結果通知用SNSトピックの設定。
    sns_topic = optional(object({
      resource_prefix = optional(string, "sns-")
      name_short      = optional(string, "guardduty-findings")
      # (Optional) When true, use name_short directly as the AWS resource name.
      # trueの場合、name_shortをそのままリソース名として使用する。
      use_name_short_for_resource_name = optional(bool, false)
      # (Optional) List of email addresses to receive GuardDuty finding notifications.
      # GuardDuty検出結果の通知先メールアドレスリスト。
      notification_email_addresses = optional(list(string), [])
    }), {})
  })

  validation {
    condition = contains([
      "FIFTEEN_MINUTES",
      "ONE_HOUR",
      "SIX_HOURS",
    ], var.guardduty.finding_publishing_frequency)
    error_message = "guardduty.finding_publishing_frequencyは次のいずれかを指定してください: FIFTEEN_MINUTES, ONE_HOUR, SIX_HOURS"
  }

  default = {}
}

variable "billing" {
  description = "Billing access and budget alert configuration / 請求情報アクセス・予算超過通知設定"
  sensitive   = false
  nullable    = false

  type = object({
    # Budget configuration for cost management.
    # コスト管理用の予算設定。
    budget = optional(object({
      resource_prefix = optional(string, "budget-")
      name_short      = optional(string, "monthly")
      # (Optional) When true, use name_short directly as the AWS resource name.
      # trueの場合、name_shortをそのままリソース名として使用する。
      use_name_short_for_resource_name = optional(bool, false)
      # (Required) The amount of cost or usage being measured for a budget.
      # 予算額(USD)。この金額を基準に通知閾値が計算される。
      limit_amount = optional(string, "100")
      # (Optional) The unit of measurement used for the budget forecast, actual spend, or budget threshold.
      # 予算の通貨単位。
      limit_unit = optional(string, "USD")
      # (Optional) The length of time until a budget resets the actual and forecasted spend.
      # 予算のリセット期間。MONTHLY, QUARTERLY, ANNUALLY から選択。
      time_unit = optional(string, "MONTHLY")
      # Budget notification thresholds and email addresses.
      # 予算通知の閾値と通知先設定。
      notifications = optional(list(object({
        # (Required) Comparison operator: GREATER_THAN, LESS_THAN, EQUAL_TO.
        # 比較演算子。
        comparison_operator = optional(string, "GREATER_THAN")
        # (Required) Threshold when the notification should be sent (percentage).
        # 通知を送信する閾値(パーセンテージ)。
        threshold = optional(number, 80)
        # (Required) Type of threshold: PERCENTAGE or ABSOLUTE_VALUE.
        # 閾値の種類。
        threshold_type = optional(string, "PERCENTAGE")
        # (Required) Whether the notification is for how much you have spent (ACTUAL) or are forecasted to spend (FORECASTED).
        # 実績値(ACTUAL)と予測値(FORECASTED)のどちらで通知するか。
        notification_type = optional(string, "ACTUAL")
        # (Optional) List of email addresses to receive budget notifications.
        # 予算通知の送信先メールアドレスリスト。
        subscriber_email_addresses = optional(list(string), [])
      })), [
        {
          comparison_operator        = "GREATER_THAN"
          threshold                  = 80
          threshold_type             = "PERCENTAGE"
          notification_type          = "ACTUAL"
          subscriber_email_addresses = []
        },
        {
          comparison_operator        = "GREATER_THAN"
          threshold                  = 100
          threshold_type             = "PERCENTAGE"
          notification_type          = "ACTUAL"
          subscriber_email_addresses = []
        },
        {
          comparison_operator        = "GREATER_THAN"
          threshold                  = 80
          threshold_type             = "PERCENTAGE"
          notification_type          = "FORECASTED"
          subscriber_email_addresses = []
        }
      ])
    }), {})
  })

  validation {
    condition = contains([
      "MONTHLY",
      "QUARTERLY",
      "ANNUALLY",
      "DAILY",
    ], var.billing.budget.time_unit)
    error_message = "billing.budget.time_unitは次のいずれかを指定してください: MONTHLY, QUARTERLY, ANNUALLY, DAILY"
  }

  validation {
    condition = alltrue([
      for n in var.billing.budget.notifications : contains([
        "GREATER_THAN",
        "LESS_THAN",
        "EQUAL_TO",
      ], n.comparison_operator)
    ])
    error_message = "billing.budget.notifications[].comparison_operatorは次のいずれかを指定してください: GREATER_THAN, LESS_THAN, EQUAL_TO"
  }

  validation {
    condition = alltrue([
      for n in var.billing.budget.notifications : contains([
        "ACTUAL",
        "FORECASTED",
      ], n.notification_type)
    ])
    error_message = "billing.budget.notifications[].notification_typeは次のいずれかを指定してください: ACTUAL, FORECASTED"
  }

  validation {
    condition = alltrue([
      for n in var.billing.budget.notifications : contains([
        "PERCENTAGE",
        "ABSOLUTE_VALUE",
      ], n.threshold_type)
    ])
    error_message = "billing.budget.notifications[].threshold_typeは次のいずれかを指定してください: PERCENTAGE, ABSOLUTE_VALUE"
  }

  default = {}
}
