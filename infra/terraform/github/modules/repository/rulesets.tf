# [Repository Rulesets]

# Phase-based branch protection:
# - IN_ACTIVE_DEVELOPMENT: Branch protections are NOT applied at all. Delivery speed is prioritized.
# - MAINTENANCE: Branch protections are fully applied with strict settings (PR reviews, signed commits, etc.).
#
# フェーズベースのブランチプロテクション:
# - IN_ACTIVE_DEVELOPMENT: ブランチプロテクションは一切適用されない。デリバリー速度を優先する。
# - MAINTENANCE: ブランチプロテクションが厳格に適用される(PRレビュー・署名コミット等)。

# Manages branch protection rulesets for each environment branch.
# 環境ブランチごとのブランチプロテクションルールを管理する。PRレビュー必須・ステータスチェック・デプロイメント要件を設定。
resource "github_repository_ruleset" "branch_protection" {
  # refs: https://registry.terraform.io/providers/integrations/github/latest/docs/resources/repository_ruleset
  depends_on = [github_repository.this, github_branch.this]
  for_each = {
    for environment, branch_protection in var.rulesets.branch_protection : environment => branch_protection
    # IN_ACTIVE_DEVELOPMENT: ブランチプロテクションは一切適用しない（デリバリー優先）
    # MAINTENANCE: enabledがtrueの環境にブランチプロテクションを適用する
    if branch_protection.enabled && var.common.github.phase == "MAINTENANCE"
  }

  # (Required) The name of the ruleset.
  name = format("%s-branch-protection-rules", each.key)

  # (Required) Name of the repository to apply ruleset to.
  repository = github_repository.this.name

  # (Required) Possible values: branch, tag, push.
  target = "branch"

  # (Required) Possible values: disabled, active, evaluate.
  enforcement = "active"

  # (Optional) Parameters for a repository ruleset condition.
  conditions {
    # (Optional) Required for branch and tag targets. Must NOT be set for push targets.
    ref_name {
      # (Required) Array of ref names or patterns to include. Accepts ~DEFAULT_BRANCH or ~ALL.
      include = [format("refs/heads/%s", each.key)]
      # (Required) Array of ref names or patterns to exclude.
      exclude = []
    }
  }

  # (Optional) The actors that can bypass the rules in this ruleset.
  bypass_actors {
    # (Optional) The ID of the actor that can bypass a ruleset. OrganizationAdmin = 1.
    actor_id = 1 # organization_admin
    # (Required) Type of actor that can bypass: RepositoryRole, Team, Integration, OrganizationAdmin, DeployKey.
    actor_type = "OrganizationAdmin"
    # (Optional) When the actor can bypass: always, pull_request, exempt.
    bypass_mode = "always"
  }

  bypass_actors {
    # (Optional) The ID of the actor that can bypass a ruleset. RepositoryRole admin = 5.
    actor_id = 5 # admin
    actor_type  = "RepositoryRole"
    bypass_mode = "always"
  }

  # (Required) Rules within the ruleset.
  rules {
    # (Optional) Only allow users with bypass permission to create matching refs.
    creation = true # bypass_actorsのみ作成が可能
    # (Optional) Only allow users with bypass permissions to delete matching refs.
    deletion = true # bypass_actorsのみ削除が可能
    # (Optional) Only allow users with bypass permission to update matching refs.
    update = false # bypass_actorsのみ更新が可能
    # (Optional) Branch can pull changes from upstream repository.
    update_allows_fetch_and_merge = false # forked repository向け設定
    # (Optional) Prevent users with push access from force pushing to branches.
    non_fast_forward = true # force push禁止 (MAINTENANCE: 厳格)
    # (Optional) Prevent merge commits from being pushed to matching branches.
    required_linear_history = true # merge commit禁止
    # (Optional) Commits pushed to matching branches must have verified signatures.
    required_signatures = true # signatures必須 (MAINTENANCE: 厳格)

    # (Optional) Require all commits be made to a non-target branch and submitted via a pull request.
    pull_request {
      # (Optional) New commits pushed will dismiss previous approvals. Defaults to false.
      dismiss_stale_reviews_on_push = true # 新しいpushで古い承認が無効となる
      # (Optional) Code owner approval required. Defaults to false.
      require_code_owner_review = true # CODEOWNERSからの承認必須
      # (Optional) Latest push must be approved by non-author. Defaults to false.
      require_last_push_approval = true # 最後にpushした人以外からの承認必須
      # (Optional) Number of approving reviews required before merge. Defaults to 0.
      required_approving_review_count = each.value.required_approving_review_count # 承認必須のレビュー数
      # (Optional) All conversations must be resolved before merge. Defaults to false.
      required_review_thread_resolution = true # レビューコメントの解決必須
    }

    # (Optional) Environments that must be successfully deployed to before merge.
    dynamic "required_deployments" {
      for_each = each.value.required_deployments

      content {
        # (Required) Environments that must be successfully deployed before merge.
        required_deployment_environments = each.value.required_deployments
      }
    }

    # (Optional) Status checks that must pass before branches can be merged.
    dynamic "required_status_checks" {
      for_each = each.value.required_status_checks.enabled ? [1] : []

      content {
        # (Optional) PRs targeting matching branch must be tested with latest code. Defaults to false.
        strict_required_status_checks_policy = true

        # (Required) Status checks that are required (min 1).
        dynamic "required_check" {
          for_each = each.value.required_status_checks.contexts

          content {
            # (Required) The status check context name that must be present on commit.
            context = required_check.value
          }
        }
      }
    }
  }
}

# ============================================================================
# The following resources are commented out as there is no current use case.
# Uncomment and add corresponding variables as needed.
# 以下のリソースは現時点でユースケースがないためコメントアウト。
# 必要に応じてコメントを外し、対応するvariableを追加して使用してください。
# ============================================================================

# [Repository Rulesets - Branch Naming]
# Manages a repository ruleset for enforcing branch naming conventions.
# repositoryレベルのブランチ命名規則を管理する。Organization rulesetで一括管理する場合は不要。
# refs: https://registry.terraform.io/providers/integrations/github/latest/docs/resources/repository_ruleset
# Purpose: Enforce consistent branch naming patterns (e.g., feature/*, bugfix/*) at the repository level.
# 用途: repository単位でブランチ命名パターンを強制する場合に使用する。
# Commented out: Branch naming rules are managed at the organization level via github_organization_ruleset.
# コメントアウト理由: ブランチ命名規則はOrganizationレベルのrulesetで管理しているため、repositoryレベルでは不要。
#
# resource "github_repository_ruleset" "branch_name_patterns" {
#   # refs: https://registry.terraform.io/providers/integrations/github/latest/docs/resources/repository_ruleset
#   depends_on = [github_repository.this]
#   count      = var.rulesets.branch_name_patterns.enabled ? 1 : 0
#
#   # (Required) The name of the ruleset.
#   name        = "branch-name-patterns"
#   # (Required) Name of the repository to apply ruleset to.
#   repository  = github_repository.this.name
#   # (Required) Possible values: branch, tag, push.
#   target      = "branch"
#   # (Required) Possible values: disabled, active, evaluate.
#   enforcement = "active"
#
#   conditions {
#     ref_name {
#       include = ["~ALL"]
#       exclude = []
#     }
#   }
#
#   rules {
#     branch_name_pattern {
#       name     = var.rulesets.branch_name_patterns.name
#       operator = var.rulesets.branch_name_patterns.operator
#       pattern  = var.rulesets.branch_name_patterns.pattern
#     }
#   }
# }

# [Repository Rulesets - Tag Naming]
# Manages a repository ruleset for enforcing semantic versioning tag patterns.
# repositoryレベルのgit tag命名規則を管理する。セマンティックバージョニングを強制する。Dockerイメージタグとは別。
# refs: https://registry.terraform.io/providers/integrations/github/latest/docs/resources/repository_ruleset
# Purpose: Enforce semantic versioning tag patterns (e.g., v1.0.0) at the repository level.
# 用途: repository単位でtagの命名パターンを強制する場合に使用する。
# Commented out: Tag naming rules are managed at the organization level via github_organization_ruleset.
# コメントアウト理由: tag命名規則はOrganizationレベルのrulesetで管理しているため、repositoryレベルでは不要。
#
# resource "github_repository_ruleset" "tag_name_pattern" {
#   # refs: https://registry.terraform.io/providers/integrations/github/latest/docs/resources/repository_ruleset
#   count = var.rulesets.semver_tag_patterns.enabled ? 1 : 0
#
#   name        = "tag-name-pattern"
#   repository  = github_repository.this.name
#   target      = "tag"
#   enforcement = "active"
#
#   rules {
#     tag_name_pattern {
#       name     = var.rulesets.semver_tag_patterns.name
#       operator = var.rulesets.semver_tag_patterns.operator
#       pattern  = var.rulesets.semver_tag_patterns.pattern
#     }
#   }
# }

# [Repository Rulesets - Commit Messages]
# Manages a repository ruleset for enforcing conventional commit message patterns.
# repositoryレベルのコミットメッセージ規則を管理する。Conventional Commitsフォーマットを強制する。
# refs: https://registry.terraform.io/providers/integrations/github/latest/docs/resources/repository_ruleset
# Purpose: Enforce conventional commit message format at the repository level.
# 用途: repository単位でコミットメッセージのフォーマットを強制する場合に使用する。
# Commented out: Commit message rules are managed at the organization level via github_organization_ruleset.
# コメントアウト理由: コミットメッセージ規則はOrganizationレベルのrulesetで管理しているため、repositoryレベルでは不要。
#
# resource "github_repository_ruleset" "commit" {
#   # refs: https://registry.terraform.io/providers/integrations/github/latest/docs/resources/repository_ruleset
#   depends_on = [github_repository.this]
#   count      = var.rulesets.conventional_commits.enabled ? 1 : 0
#
#   name        = "commit-rules"
#   repository  = github_repository.this.name
#   target      = "branch"
#   enforcement = "active"
#
#   conditions {
#     ref_name {
#       include = ["~ALL"]
#       exclude = []
#     }
#   }
#
#   rules {
#     commit_message_pattern {
#       name     = var.rulesets.conventional_commits.name
#       operator = var.rulesets.conventional_commits.operator
#       pattern  = var.rulesets.conventional_commits.pattern
#     }
#   }
# }
