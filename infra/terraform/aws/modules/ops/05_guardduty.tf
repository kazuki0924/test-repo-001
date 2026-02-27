# [GuardDuty]
# Manages Amazon GuardDuty for intelligent threat detection.
# Amazon GuardDutyを設定し、AWSアカウントに対する脅威(不正アクセス、マルウェア、異常動作等)をリアルタイムで検出する。
# 検出結果はSNSトピック経由でメール通知される。

locals {
  guardduty_sns_topic = {
    name = var.guardduty.sns_topic.use_name_short_for_resource_name ? var.guardduty.sns_topic.name_short : "${var.common.prefix}${var.guardduty.sns_topic.resource_prefix}${var.guardduty.sns_topic.name_short}${var.common.suffix}"
  }
}

# [GuardDuty Detector]
# Creates a GuardDuty detector for threat detection.
# GuardDutyのディテクターを作成する。有効にするとVPCフローログ、CloudTrailイベント、DNSログを自動的に分析し、脅威を検出する。
resource "aws_guardduty_detector" "this" {
  # refs: https://registry.terraform.io/providers/hashicorp/aws/latest/docs/resources/guardduty_detector
  count = !var.is_test ? 1 : 0 # Skip creation during tests / テスト時には作成しない

  # (Optional) Enable monitoring and feedback reporting. Setting to false is equivalent to "suspending" GuardDuty. Defaults to true.
  enable = var.guardduty.enable

  # (Optional) Specifies the frequency of notifications sent for subsequent finding occurrences.
  finding_publishing_frequency = var.guardduty.finding_publishing_frequency

  # (Optional) Key-value map of resource tags.
  tags = {
    Name      = "${var.common.prefix}guardduty${var.common.suffix}"
    NameShort = "guardduty"
  }

  lifecycle {
    ignore_changes = [
      tags["CreatedAt"],
      tags["CreatedDate"]
    ]
  }
}

# [SNS Topic]
# Creates an SNS topic for GuardDuty finding notifications.
# GuardDuty検出結果の通知用SNSトピックを作成する。EventBridge経由で検出結果を受信し、メールで通知する。
resource "aws_sns_topic" "guardduty" {
  # refs: https://registry.terraform.io/providers/hashicorp/aws/latest/docs/resources/sns_topic
  count = !var.is_test ? 1 : 0 # Skip creation during tests / テスト時には作成しない

  # (Optional) The name of the topic.
  name = local.guardduty_sns_topic.name

  # (Optional) Key-value map of resource tags.
  tags = {
    Name      = local.guardduty_sns_topic.name
    NameShort = var.guardduty.sns_topic.name_short
  }

  lifecycle {
    ignore_changes = [
      tags["CreatedAt"],
      tags["CreatedDate"]
    ]
  }
}

# Generates the SNS topic policy to allow EventBridge to publish GuardDuty findings.
# EventBridgeからGuardDuty検出結果をSNSトピックにパブリッシュすることを許可するポリシーを生成する。
data "aws_iam_policy_document" "guardduty_sns" {
  # refs: https://registry.terraform.io/providers/hashicorp/aws/latest/docs/data-sources/iam_policy_document

  statement {
    sid    = "AllowEventBridgePublish"
    effect = "Allow"
    principals {
      type        = "Service"
      identifiers = ["events.amazonaws.com"]
    }
    actions   = ["sns:Publish"]
    resources = ["arn:aws:sns:${var.common.aws.region}:${data.aws_caller_identity.current.account_id}:${local.guardduty_sns_topic.name}"]
  }
}

# [SNS Topic Policy]
# Attaches the policy allowing EventBridge to publish to the GuardDuty SNS topic.
# EventBridgeからの通知を許可するポリシーをGuardDuty SNSトピックにアタッチする。
resource "aws_sns_topic_policy" "guardduty" {
  # refs: https://registry.terraform.io/providers/hashicorp/aws/latest/docs/resources/sns_topic_policy
  count = !var.is_test ? 1 : 0 # Skip creation during tests / テスト時には作成しない

  # (Required) The ARN of the SNS topic.
  arn = aws_sns_topic.guardduty[0].arn

  # (Required) The fully-formed AWS policy as JSON.
  policy = data.aws_iam_policy_document.guardduty_sns.json
}

# [SNS Topic Subscription]
# Creates email subscriptions for GuardDuty finding notifications.
# GuardDuty検出結果のメール通知先を設定する。メールアドレスごとにサブスクリプションを作成する。
resource "aws_sns_topic_subscription" "guardduty_email" {
  # refs: https://registry.terraform.io/providers/hashicorp/aws/latest/docs/resources/sns_topic_subscription
  for_each = {
    for email in var.guardduty.sns_topic.notification_email_addresses : email => email
    if !var.is_test # Skip creation during tests / テスト時には作成しない
  }

  # (Required) ARN of the SNS topic to subscribe to.
  topic_arn = aws_sns_topic.guardduty[0].arn

  # (Required) Protocol to use.
  protocol = "email"

  # (Required) Endpoint to send data to.
  endpoint = each.value
}

# [EventBridge Rule]
# Creates an EventBridge rule to capture GuardDuty finding events.
# GuardDuty検出結果イベントをキャプチャするEventBridgeルールを作成する。
resource "aws_cloudwatch_event_rule" "guardduty_findings" {
  # refs: https://registry.terraform.io/providers/hashicorp/aws/latest/docs/resources/cloudwatch_event_rule
  count = !var.is_test ? 1 : 0 # Skip creation during tests / テスト時には作成しない

  # (Optional) The name of the rule.
  name = "${local.guardduty_sns_topic.name}-findings"

  # (Optional) The description of the rule.
  description = "Capture GuardDuty finding events and forward to SNS / GuardDuty検出結果イベントをキャプチャしてSNSに転送する"

  # (Optional) The event pattern described as a JSON object.
  event_pattern = jsonencode({
    source      = ["aws.guardduty"]
    detail-type = ["GuardDuty Finding"]
  })

  # (Optional) Key-value map of resource tags.
  tags = {
    Name      = "${local.guardduty_sns_topic.name}-findings"
    NameShort = var.guardduty.sns_topic.name_short
  }

  lifecycle {
    ignore_changes = [
      tags["CreatedAt"],
      tags["CreatedDate"]
    ]
  }
}

# [EventBridge Target]
# Forwards GuardDuty finding events to the SNS topic.
# GuardDuty検出結果イベントをSNSトピックに転送するEventBridgeターゲットを作成する。
resource "aws_cloudwatch_event_target" "guardduty_sns" {
  # refs: https://registry.terraform.io/providers/hashicorp/aws/latest/docs/resources/cloudwatch_event_target
  count = !var.is_test ? 1 : 0 # Skip creation during tests / テスト時には作成しない

  # (Required) The name of the rule.
  rule = aws_cloudwatch_event_rule.guardduty_findings[0].name

  # (Required) The Amazon Resource Name (ARN) of the target.
  arn = aws_sns_topic.guardduty[0].arn

  # (Optional) The unique target assignment ID.
  target_id = "guardduty-findings-sns"
}
