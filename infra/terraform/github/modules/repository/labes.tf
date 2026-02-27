# [Issue Labels]

# [Issue Labels (Authoritative)]
# Manages all issue labels for a GitHub repository. This is authoritative - it will remove any labels not defined.
# repositoryの全Issueラベルを一括管理する。定義されていないラベルは削除される権威的リソース。
# Labels are automatically parsed from .github/issue-labeler.yml via the bash script:
#   scripts/bash/terraform/parse_issue_labeler_yml.sh
# ラベルはbashスクリプトで.github/issue-labeler.ymlから自動パースされる。

# refs: https://docs.github.com/en/rest/issues/labels?apiVersion=2022-11-28
resource "github_issue_labels" "this" {
  # refs: https://registry.terraform.io/providers/integrations/github/latest/docs/resources/issue_labels
  depends_on = [github_repository.this]

  # (Required) The GitHub repository.
  repository = github_repository.this.name

  # (Required) A list of label definitions.
  # Labels are populated from var.issue_labels, which is parsed from .github/issue-labeler.yml
  # via scripts/bash/terraform/parse_issue_labeler_yml.sh
  dynamic "label" {
    for_each = var.issue_labels

    content {
      # (Required) The name of the label.
      name = label.value.name

      # (Required) A 6-character hex code, without the leading #, identifying the color.
      color = label.value.color

      # (Optional) A short description of the label.
      description = label.value.description
    }
  }
}

# ============================================================================
# The following resources are commented out as there is no current use case.
# Uncomment and add corresponding variables as needed.
# 以下のリソースは現時点でユースケースがないためコメントアウト。
# 必要に応じてコメントを外し、対応するvariableを追加して使用してください。
# ============================================================================

# [Issue Labels (Non-Authoritative)]
# Manages issue labels for a GitHub repository.
# repositoryのIssueラベルを管理する。カスタムラベルを定義してIssueやPRの分類を統一する。
# refs: https://registry.terraform.io/providers/integrations/github/latest/docs/resources/issue_label
# Purpose: Create custom issue labels for consistent categorization of issues and pull requests.
# 用途: Issueやプルリクエストの分類を統一するためにカスタムラベルを作成する場合に使用する。
# Commented out: Using the authoritative github_issue_labels resource above instead.
# コメントアウト理由: 上記の権威的リソースgithub_issue_labelsを使用しているため不要。
#
# resource "github_issue_label" "this" {
#   # refs: https://registry.terraform.io/providers/integrations/github/latest/docs/resources/issue_label
#
#   # (Required) The GitHub repository.
#   repository = github_repository.this.name
#
#   # (Required) The name of the label.
#   name = "Urgent"
#
#   # (Required) A 6-character hexadecimal code that identifies the label's color.
#   color = "FF0000"
#
#   # (Optional) A short description of the label.
#   # description = "Urgent issues"
# }
