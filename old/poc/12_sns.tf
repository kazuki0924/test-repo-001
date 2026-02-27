locals {
  sns = merge(var.sns, {
    topic_name = var.sns.use_name_short_for_resource_name ? var.sns.topic_name_short : "${var.common.prefix}sns-${var.sns.topic_name_short}${var.common.suffix}"
  })
}

# [SNS (Simple Notification)]
# Provides an SNS SMS preferences resource for configuring account-level SMS sending settings.
# アカウントレベルのSMS送信設定を管理する。デフォルトのメッセージタイプ、月間支出上限、Sender IDを設定し、SMS送信の品質とコストを制御する。

resource "aws_sns_sms_preferences" "this" {
  # refs: https://registry.terraform.io/providers/hashicorp/aws/latest/docs/resources/sns_sms_preferences

  # (Optional) The type of SMS message that you will send by default. Valid values: Promotional, Transactional.
  # Transactional: OTPやアカウント通知など、高い到達率が求められるメッセージに使用する。Promotional より高コストだが優先的に配信される。
  default_sms_type = var.sns.default_sms_type

  # (Optional) A string, such as your business brand, that is displayed as the sender on the receiving device.
  # Sender IDは事前にAWSへの登録申請が必要。日本の主要キャリア(docomo/au/SoftBank)での到達確認テスト後に設定する。
  default_sender_id = var.sns.default_sender_id

  # (Optional) The maximum amount in USD that you are willing to spend each month to send SMS messages.
  # デフォルトは$1。本番利用時はService Quotasから引き上げ申請が必要。
  monthly_spend_limit = var.sns.monthly_spend_limit

  # (Optional) The percentage of successful SMS deliveries for which Amazon SNS will write logs in CloudWatch Logs.
  delivery_status_success_sampling_rate = var.sns.delivery_status_success_sampling_rate

  # (Optional) The ARN of the IAM role that allows Amazon SNS to write logs for SMS deliveries in CloudWatch Logs.
  delivery_status_iam_role_arn = var.sns.delivery_status_iam_role_arn

  # (Optional) The name of the Amazon S3 bucket to receive daily SMS usage reports from Amazon SNS.
  usage_report_s3_bucket = var.sns.usage_report_s3_bucket
}

# [SNS (Simple Notification)]
# Provides an SNS topic resource for publishing notification messages.
# SMS送信用のSNSトピック。アプリケーションからSMS送信リクエストを受け付ける集約ポイントとして使用する。

resource "aws_sns_topic" "sms" {
  # refs: https://registry.terraform.io/providers/hashicorp/aws/latest/docs/resources/sns_topic

  # (Optional) The name of the topic.
  name = local.sns.topic_name

  # (Optional) The display name of the topic.
  display_name = var.sns.topic_display_name

  # (Optional) A map of tags to assign to the resource.
  tags = {
    Name      = local.sns.topic_name
    NameShort = var.sns.topic_name_short
  }

  lifecycle {
    ignore_changes = [
      tags["CreatedAt"],
      tags["CreatedDate"]
    ]
  }
}

# [IAM (Identity & Access Management)]
# Provides an IAM role policy for granting SNS SMS publishing permissions to the ECS task role.
# ECSタスクロールにSNS SMS送信権限を付与するインラインポリシー。sns:Publishを許可し、アプリケーションからのSMS送信を可能にする。

resource "aws_iam_role_policy" "ecs_task_sns" {
  # refs: https://registry.terraform.io/providers/hashicorp/aws/latest/docs/resources/iam_role_policy

  # (Required) The name of the role policy.
  name = "${local.ecs.backend.task_role_name}-sns"

  # (Required) The name of the IAM role to associate the policy with.
  role = aws_iam_role.ecs_task.id

  # (Required) The inline policy document as a JSON formatted string.
  # Grants SNS publish permissions for SMS sending. Allows publishing to the SMS topic.
  # SNS SMS送信権限を付与する。SMSトピックへの発行を許可する。
  policy = jsonencode({
    Version = "2012-10-17"
    Statement = [
      {
        Sid    = "AllowSNSPublish"
        Effect = "Allow"
        Action = [
          "sns:Publish"
        ]
        Resource = aws_sns_topic.sms.arn
      }
    ]
  })
}

# ============================================================================
# The following resources are commented out as there is no current use case.
# Uncomment and add corresponding variables as needed.
# 以下のリソースは現時点でユースケースがないためコメントアウト。
# 必要に応じてコメントを外し、対応するvariableを追加して使用してください。
# ============================================================================

# [SNS (Simple Notification)]
# Provides an SNS topic subscription resource for subscribing endpoints to an SNS topic.
# SNSトピックにエンドポイント(SMS、Email、Lambda等)をサブスクライブする。固定の送信先が必要な場合に使用する。
# refs: https://registry.terraform.io/providers/hashicorp/aws/latest/docs/resources/sns_topic_subscription
# Purpose: Subscribe fixed endpoints (phone numbers, email addresses, Lambda functions) to the SNS topic.
# 用途: 固定の送信先(電話番号、メールアドレス、Lambda関数等)をSNSトピックにサブスクライブする場合に使用する。
# Commented out: SMS sending will be done via direct publish (sns:Publish with PhoneNumber) from the application, not through topic subscriptions.
# コメントアウト理由: SMS送信はアプリケーションからの直接発行(PhoneNumber指定のsns:Publish)で行うため、トピックサブスクリプションは不要。
#
# resource "aws_sns_topic_subscription" "sms" {
#   # refs: https://registry.terraform.io/providers/hashicorp/aws/latest/docs/resources/sns_topic_subscription
#
#   # (Required) ARN of the SNS topic to subscribe to.
#   topic_arn = aws_sns_topic.sms.arn
#
#   # (Required) Protocol to use. Valid values: sms, sqs, lambda, email, email-json, http, https, application, firehose.
#   protocol = "sms"
#
#   # (Required) Endpoint to send data to.
#   endpoint = "+81XXXXXXXXXX"
# }

# [SNS (Simple Notification)]
# Provides an SNS topic policy resource for defining access control on an SNS topic.
# SNSトピックへのアクセス制御ポリシーを定義する。クロスアカウントアクセスや特定のAWSサービスからの発行許可に使用する。
# refs: https://registry.terraform.io/providers/hashicorp/aws/latest/docs/resources/sns_topic_policy
# Purpose: Define resource-based access policies for cross-account access or service integrations.
# 用途: クロスアカウントアクセスや他AWSサービス(CloudWatch Alarms等)からの発行許可が必要な場合に使用する。
# Commented out: Current setup only requires same-account access from the ECS task role.
# コメントアウト理由: 現時点ではECSタスクロールからの同一アカウント内アクセスのみのため不要。
#
# resource "aws_sns_topic_policy" "sms" {
#   # refs: https://registry.terraform.io/providers/hashicorp/aws/latest/docs/resources/sns_topic_policy
#
#   # (Required) The ARN of the SNS topic.
#   arn = aws_sns_topic.sms.arn
#
#   # (Required) The fully-formed AWS policy as JSON.
#   policy = data.aws_iam_policy_document.sns_topic_policy.json
# }
