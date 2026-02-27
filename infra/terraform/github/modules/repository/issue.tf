# [Issue]

# ============================================================================
# The following resources are commented out as there is no current use case.
# Uncomment and add corresponding variables as needed.
# 以下のリソースは現時点でユースケースがないためコメントアウト。
# 必要に応じてコメントを外し、対応するvariableを追加して使用してください。
# ============================================================================

# [Issue]
# Manages issues for a GitHub repository.
# repositoryのIssueを管理する。自動Issue作成やテンプレートIssueの管理に使用。
# refs: https://registry.terraform.io/providers/integrations/github/latest/docs/resources/issue
# Purpose: Create and manage issues programmatically for automated workflows.
# 用途: 自動化ワークフローの一部としてIssueをプログラム的に作成・管理する場合に使用する。
# Commented out: Issues are not currently created via Terraform.
# コメントアウト理由: 現時点ではTerraformでIssueを作成していないため不要。
#
# resource "github_issue" "this" {
#   # refs: https://registry.terraform.io/providers/integrations/github/latest/docs/resources/issue
#
#   # (Required) The GitHub repository name.
#   repository = github_repository.this.name
#
#   # (Required) Title of the issue.
#   title = "Bug Report"
#
#   # (Optional) Body of the issue.
#   body = "Description of the issue"
#
#   # (Optional) List of labels to attach to the issue.
#   labels = ["bug"]
#
#   # (Optional) List of Logins to assign to the issue.
#   assignees = []
#
#   # (Optional) Milestone number to assign to the issue.
#   # milestone_number = 1
# }
