# ============================================================================
# The following resources are commented out as there is no current use case.
# Uncomment and add corresponding variables as needed.
# 以下のリソースは現時点でユースケースがないためコメントアウト。
# 必要に応じてコメントを外し、対応するvariableを追加して使用してください。
# ============================================================================

# [Organization Webhook]
# Manages webhooks at the organization level.
# Organization全体のWebhookを管理する。組織内の全repositoryに対するイベント通知を一元設定する。
# refs: https://registry.terraform.io/providers/integrations/github/latest/docs/resources/organization_webhook
# Purpose: Configure organization-wide webhooks for event notifications to external services (e.g., Slack, CI/CD).
# 用途: 外部サービス(Slack、CI/CD等)へのイベント通知のためにOrganization全体のWebhookを設定する場合に使用する。
# Commented out: Organization webhooks are not currently managed via Terraform.
# コメントアウト理由: 現時点ではOrganizationレベルのWebhookをTerraformで管理していないため不要。
#
# resource "github_organization_webhook" "this" {
#   # refs: https://registry.terraform.io/providers/integrations/github/latest/docs/resources/organization_webhook
#
#   # (Required) A list of events which should trigger the webhook.
#   events = ["push"]
#
#   # (Required) Key/value pair of configuration for this webhook.
#   configuration {
#     # (Required) The URL of the webhook.
#     url = "https://example.com/webhook"
#
#     # (Required) The content type for the payload. Can be form or json.
#     content_type = "json"
#
#     # (Optional) The shared secret for the webhook.
#     secret = null
#
#     # (Optional) Whether to skip SSL certificate verification. Defaults to false.
#     insecure_ssl = false
#   }
#
#   # (Optional) Whether the webhook receives events. Defaults to true.
#   active = true
#
#   # (Optional) The type of the webhook. Default and only option: web.
#   # name = "web"
# }
