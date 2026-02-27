# [Billing & Budget]
# Manages AWS Budgets for cost monitoring and budget alert notifications.
# AWSの予算管理と予算超過通知を設定する。月額予算を設定し、閾値超過時にメール通知する。
#
# NOTE: IAM users' access to billing information is configured at the account level
# via AWS Organizations (iam_user_access_to_billing = "ALLOW" in account settings).
# IAMユーザーの請求情報へのアクセス許可は、Organizations のアカウント設定で制御する。

locals {
  budget = {
    name = var.billing.budget.use_name_short_for_resource_name ? var.billing.budget.name_short : "${var.common.prefix}${var.billing.budget.resource_prefix}${var.billing.budget.name_short}${var.common.suffix}"
  }
}

# [Budgets Budget]
# Creates a monthly cost budget with notification thresholds.
# 月額コスト予算を作成し、設定した閾値で通知を送信する。実績値と予測値の両方で監視可能。
resource "aws_budgets_budget" "this" {
  # refs: https://registry.terraform.io/providers/hashicorp/aws/latest/docs/resources/budgets_budget
  count = !var.is_test ? 1 : 0 # Skip creation during tests / テスト時には作成しない

  # (Optional) The name of a budget. Unique within accounts.
  name = local.budget.name

  # (Required) Whether this budget tracks monetary cost or usage.
  budget_type = "COST"

  # (Required) The amount of cost or usage being measured for a budget.
  limit_amount = var.billing.budget.limit_amount

  # (Required) The unit of measurement used for the budget forecast, actual spend, or budget threshold.
  limit_unit = var.billing.budget.limit_unit

  # (Required) The length of time until a budget resets the actual and forecasted spend.
  time_unit = var.billing.budget.time_unit

  # Cost types configuration for the budget
  # 予算に含めるコストの種類を設定する
  cost_types {
    # Include credits
    include_credit = false
    # Include discounts
    include_discount = true
    # Include other subscriptions
    include_other_subscription = true
    # Include recurring
    include_recurring = true
    # Include refund
    include_refund = false
    # Include subscription
    include_subscription = true
    # Include support
    include_support = true
    # Include tax
    include_tax = true
    # Include upfront
    include_upfront = true
    # Use blended cost
    use_blended = false
  }

  # Budget notifications
  # 予算通知設定。閾値を超過した際にメールで通知する。
  dynamic "notification" {
    for_each = [for n in var.billing.budget.notifications : n if length(n.subscriber_email_addresses) > 0]
    content {
      # (Required) Comparison operator to use to evaluate the condition.
      comparison_operator = notification.value.comparison_operator

      # (Required) Threshold when the notification should be sent.
      threshold = notification.value.threshold

      # (Required) What kind of threshold is defined.
      threshold_type = notification.value.threshold_type

      # (Required) What kind of budget value to notify on.
      notification_type = notification.value.notification_type

      # (Optional) E-Mail addresses to notify.
      subscriber_email_addresses = notification.value.subscriber_email_addresses
    }
  }

  # (Optional) Key-value map of resource tags.
  tags = {
    Name      = local.budget.name
    NameShort = var.billing.budget.name_short
  }

  lifecycle {
    ignore_changes = [
      tags["CreatedAt"],
      tags["CreatedDate"]
    ]
  }
}
