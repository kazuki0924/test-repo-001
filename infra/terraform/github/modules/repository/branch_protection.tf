# [Branch Protection v3]

# ============================================================================
# The following resources are commented out as there is no current use case.
# Uncomment and add corresponding variables as needed.
# 以下のリソースは現時点でユースケースがないためコメントアウト。
# 必要に応じてコメントを外し、対応するvariableを追加して使用してください。
# ============================================================================

# [Branch Protection v3]
# Manages branch protection rules for a GitHub repository using the v3 API.
# v3 APIを使用したブランチプロテクションルールを管理する。レガシーAPIのため新規利用はgithub_repository_rulesetを推奨。
# refs: https://registry.terraform.io/providers/integrations/github/latest/docs/resources/branch_protection_v3
# Purpose: Configure branch protection with push restrictions and required status checks using the legacy v3 API.
# 用途: レガシーv3 APIでブランチプロテクション(プッシュ制限、ステータスチェック必須)を設定する場合に使用する。
# Commented out: Branch protection is managed via github_repository_ruleset (rulesets.tf) which uses the newer API.
# コメントアウト理由: ブランチプロテクションはより新しいAPIを使用するgithub_repository_ruleset(rulesets.tf)で管理しているため不要。
#
# resource "github_branch_protection_v3" "example" {
#   # refs: https://registry.terraform.io/providers/integrations/github/latest/docs/resources/branch_protection_v3
#
#   # (Required) The GitHub repository name.
#   repository = github_repository.this.name
#
#   # (Required) The Git branch to protect.
#   branch = "main"
#
#   # (Optional) Enforce restrictions for users and teams with push access.
#   restrictions {
#     users = ["foo-user"]
#   }
# }

# [Branch Protection (GraphQL v4 API)]
# Manages branch protection rules for a GitHub repository using the GraphQL v4 API.
# GraphQL v4 APIを使用したブランチプロテクションルールを管理する。レガシーAPIのため新規利用はgithub_repository_rulesetを推奨。
# refs: https://registry.terraform.io/providers/integrations/github/latest/docs/resources/branch_protection
# Purpose: Configure branch protection with status checks, PR reviews, and push restrictions using the GraphQL v4 API.
# 用途: GraphQL v4 APIでブランチプロテクション(ステータスチェック、PRレビュー、プッシュ制限)を設定する場合に使用する。
# Commented out: Branch protection is managed via github_repository_ruleset (rulesets.tf) which uses the newer rulesets API.
# コメントアウト理由: ブランチプロテクションはより新しいrulesets APIを使用するgithub_repository_ruleset(rulesets.tf)で管理しているため不要。
#
# resource "github_branch_protection" "this" {
#   # refs: https://registry.terraform.io/providers/integrations/github/latest/docs/resources/branch_protection
#
#   # (Required) The name or node ID of the repository associated with this branch protection rule.
#   repository_id = github_repository.this.node_id
#
#   # (Required) Identifies the protection rule pattern.
#   pattern = "main"
#
#   # (Optional) Setting this to true enforces status checks for repository administrators.
#   enforce_admins = false
#
#   # (Optional) Boolean, setting this to true requires all commits to be signed with GPG.
#   require_signed_commits = false
#
#   # (Optional) Enforces a linear commit Git history, which prevents anyone from pushing merge commits to a branch.
#   required_linear_history = false
#
#   # (Optional) Setting this to true requires all conversations on code to be resolved before a pull request can be merged.
#   require_conversation_resolution = false
#
#   # (Optional) Setting this to true allows the branch to be deleted.
#   allows_deletions = false
#
#   # (Optional) Setting this to true enables force pushes on the branch to everyone.
#   allows_force_pushes = false
#
#   # (Optional) Setting this to true will make the branch read-only. Defaults to false.
#   lock_branch = false
#
#   # (Optional) The list of actor Names/IDs that are allowed to bypass force push restrictions.
#   force_push_bypassers = []
#
#   # (Optional) Enforce restrictions for required status checks.
#   # required_status_checks {
#   #   # (Optional) Require branches to be up to date before merging. Defaults to false.
#   #   strict = false
#   #
#   #   # (Optional) The list of status checks to require in order to merge into this branch.
#   #   contexts = []
#   # }
#
#   # (Optional) Enforce restrictions for pull request reviews.
#   # required_pull_request_reviews {
#   #   # (Optional) Dismiss approved reviews automatically when a new commit is pushed. Defaults to false.
#   #   dismiss_stale_reviews = false
#   #
#   #   # (Optional) Restrict pull request review dismissals.
#   #   restrict_dismissals = false
#   #
#   #   # (Optional) The list of actor Names/IDs with dismissal access.
#   #   dismissal_restrictions = []
#   #
#   #   # (Optional) The list of actor Names/IDs that are allowed to bypass pull request requirements.
#   #   pull_request_bypassers = []
#   #
#   #   # (Optional) Require an approved review in pull requests including files with a designated code owner. Defaults to false.
#   #   require_code_owner_reviews = false
#   #
#   #   # (Optional) Require x number of approvals to satisfy branch protection requirements (0-6).
#   #   required_approving_review_count = 0
#   #
#   #   # (Optional) Require that the most recent push must be approved by someone other than the last pusher. Defaults to false.
#   #   require_last_push_approval = false
#   # }
#
#   # (Optional) Restrict pushes to matching branches.
#   # restrict_pushes {
#   #   # (Optional) Setting this to false allows people, teams, or apps to create new branches matching this rule. Defaults to true.
#   #   blocks_creations = true
#   #
#   #   # (Optional) The list of actor Names/IDs that may push to the branch.
#   #   push_allowances = []
#   # }
# }
