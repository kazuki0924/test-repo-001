# [Organization Rulesets]

# Phase-based organization rulesets:
# - IN_ACTIVE_DEVELOPMENT: Rulesets are set to "evaluate" mode (non-blocking, violations are logged but not enforced).
# - MAINTENANCE: Rulesets are set to "active" mode (blocking, violations prevent the action).
#
# フェーズベースのOrganizationルールセット:
# - IN_ACTIVE_DEVELOPMENT: "evaluate"モード（非ブロッキング、違反はログされるが強制されない）。デリバリー優先。
# - MAINTENANCE: "active"モード（ブロッキング、違反はアクションを阻止する）。DevSecOps成熟度最大レベルを目指す。

# Manages an organization-level ruleset for branch naming patterns.
# Organization全体に適用するブランチ命名規則を管理する。全repositoryのブランチ名を統一する。

resource "github_organization_ruleset" "branch_name_patterns" {
  # refs: https://registry.terraform.io/providers/integrations/github/latest/docs/resources/organization_ruleset
  count = var.org_rulesets.branch_name_patterns.enabled ? 1 : 0

  # (Required) The name of the ruleset.
  name = var.org_rulesets.branch_name_patterns.name

  # (Required) Possible values: branch, tag, push.
  target = "branch"

  # (Required) Possible values: disabled, active, or evaluate.
  # IN_ACTIVE_DEVELOPMENT: evaluate（非ブロッキング）/ MAINTENANCE: active（ブロッキング）
  enforcement = local.is_maintenance ? "active" : "evaluate"

  # (Optional) Parameters for a ruleset condition.
  conditions {
    # (Optional) Branch/tag patterns block.
    ref_name {
      # (Required) Ref patterns to include. Supports ~DEFAULT_BRANCH and ~ALL.
      include = ["~ALL"]
      # (Required) Ref patterns to exclude from ruleset.
      exclude = []
    }
    # (Required) Repository name patterns to target.
    repository_name {
      include = ["~ALL"]
      exclude = []
    }
  }

  # (Required) Rules within the ruleset.
  rules {
    # (Optional) Branch naming pattern enforcement block.
    branch_name_pattern {
      # (Optional) User-facing rule description.
      name = var.org_rulesets.branch_name_patterns.name
      # (Required) Matching operator: starts_with, ends_with, contains, regex.
      operator = var.org_rulesets.branch_name_patterns.operator
      # (Required) Pattern string for matching.
      pattern = var.org_rulesets.branch_name_patterns.pattern
    }
  }
}

# Manages an organization-level ruleset for semantic versioning tag patterns.
# Organization全体に適用するgit tag命名規則を管理する。セマンティックバージョニングを強制する。Dockerイメージタグとは別。

resource "github_organization_ruleset" "tag_name_pattern" {
  # refs: https://registry.terraform.io/providers/integrations/github/latest/docs/resources/organization_ruleset
  count = var.org_rulesets.semver_tag_patterns.enabled ? 1 : 0

  # (Required) The name of the ruleset.
  name = var.org_rulesets.semver_tag_patterns.name

  # (Required) Possible values: branch, tag, push.
  target = "tag"

  # (Required) Possible values: disabled, active, or evaluate.
  # IN_ACTIVE_DEVELOPMENT: evaluate（非ブロッキング）/ MAINTENANCE: active（ブロッキング）
  enforcement = local.is_maintenance ? "active" : "evaluate"

  # (Required) Rules within the ruleset.
  rules {
    # (Optional) Tag naming pattern enforcement block.
    tag_name_pattern {
      # (Optional) User-facing rule description.
      name = var.org_rulesets.semver_tag_patterns.name
      # (Required) Matching operator: starts_with, ends_with, contains, regex.
      operator = var.org_rulesets.semver_tag_patterns.operator
      # (Required) Pattern string for matching.
      pattern = var.org_rulesets.semver_tag_patterns.pattern
    }
  }
}

# Manages an organization-level ruleset for conventional commit message patterns.
# Organization全体に適用するコミットメッセージ規則を管理する。Conventional Commitsフォーマットを強制する。
# refs: https://www.conventionalcommits.org/en/v1.0.0/

resource "github_organization_ruleset" "commit" {
  # refs: https://registry.terraform.io/providers/integrations/github/latest/docs/resources/organization_ruleset
  count = var.org_rulesets.conventional_commits.enabled ? 1 : 0

  # (Required) The name of the ruleset.
  name = var.org_rulesets.conventional_commits.name

  # (Required) Possible values: branch, tag, push.
  target = "branch"

  # (Required) Possible values: disabled, active, or evaluate.
  # IN_ACTIVE_DEVELOPMENT: evaluate（非ブロッキング）/ MAINTENANCE: active（ブロッキング）
  enforcement = local.is_maintenance ? "active" : "evaluate"

  # (Optional) Parameters for a ruleset condition.
  conditions {
    ref_name {
      # (Required) Ref patterns to include. Supports ~DEFAULT_BRANCH and ~ALL.
      include = ["~ALL"]
      # (Required) Ref patterns to exclude from ruleset.
      exclude = []
    }
    # (Required) Repository name patterns to target.
    repository_name {
      include = ["~ALL"]
      exclude = []
    }
  }

  # (Required) Rules within the ruleset.
  rules {
    # (Optional) Commit message pattern matching block.
    commit_message_pattern {
      # (Optional) User-facing rule description.
      name = var.org_rulesets.conventional_commits.name
      # (Required) Matching operator: starts_with, ends_with, contains, regex.
      operator = var.org_rulesets.conventional_commits.operator
      # (Required) Pattern string for matching.
      pattern = var.org_rulesets.conventional_commits.pattern
    }
  }
}
