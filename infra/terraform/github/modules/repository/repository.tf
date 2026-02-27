locals {
  is_maintenance = var.common.github.phase == "MAINTENANCE"

  reviewer_teams = flatten([
    for environment, values in var.repository.environments : [
      for team in var.repository.environments[environment].reviewers.teams :
      {
        environment = environment
        team        = team
      }
    ]
  ])
  reviewer_users = flatten([
    for environment, values in var.repository.environments : [
      for user in var.repository.environments[environment].reviewers.users :
      {
        environment = environment
        user        = user
      }
    ]
  ])
}

# [Repository]

# Manages a GitHub repository with merge strategies, security features, and branch settings.
# GitHubrepositoryを作成・管理する。マージ戦略・セキュリティ機能・ブランチ設定を一元管理し、組織の開発標準を適用する。

# refs: https://docs.github.com/en/rest/repos/repos?apiVersion=2022-11-28#create-an-organization-repository
resource "github_repository" "this" {
  # refs: https://registry.terraform.io/providers/integrations/github/latest/docs/resources/repository

  # (Required) The name of the repository.
  name = coalesce(var.repository.name, var.common.github.repo)

  # (Optional) A description of the repository.
  description = coalesce(var.imported_description, var.repository.description)

  # (Optional) Can be public, private, or internal (for enterprise).
  visibility = coalesce(var.repository.visibility, "private")

  # (Optional) URL of a page describing the project.
  homepage_url = null

  # (Optional) Set to true to enable GitHub Issues features.
  has_issues = true

  # (Optional) Set to true to enable GitHub Discussions. Defaults to false.
  has_discussions = true

  # (Optional) Set to true to enable GitHub Projects features.
  has_projects = true

  # (Optional) Set to true to enable GitHub Wiki features.
  has_wiki = true

  # (Optional) Set to true to designate as a template repository.
  is_template = var.repository.is_template

  # (Optional) Set to false to disable merge commits.
  allow_merge_commit = false

  # (Optional) Set to false to disable squash merges.
  allow_squash_merge = true

  # (Optional) Set to false to disable rebase merges.
  allow_rebase_merge = false

  # (Optional) Set to true to enable auto-merging pull requests.
  # MAINTENANCE: false（PR自動マージを無効化し、レビューを厳格に行う）
  # IN_ACTIVE_DEVELOPMENT: variableの値をそのまま使用（デリバリー速度優先）
  allow_auto_merge = local.is_maintenance ? false : var.repository.allow_auto_merge

  # (Optional) Can be PR_TITLE or COMMIT_OR_PR_TITLE.
  squash_merge_commit_title = "PR_TITLE"

  # (Optional) Can be PR_BODY, COMMIT_MESSAGES, or BLANK.
  squash_merge_commit_message = "COMMIT_MESSAGES"

  # (Optional) Can be PR_TITLE or MERGE_MESSAGE.
  merge_commit_title = null

  # (Optional) Can be PR_BODY, PR_TITLE, or BLANK.
  merge_commit_message = null

  # (Optional) Automatically delete head branch after merge. Defaults to false.
  # GitFeatureFlowの場合、PRをマージしてもブランチを削除しない
  delete_branch_on_merge = var.common.github.git_branching_strategy == "GitFeatureFlow" ? false : true

  # (Optional) Set to true to produce an initial commit.
  auto_init = true

  # (Optional) Use gitignore template by name without extension.
  gitignore_template = null

  # (Optional) Use license template by name without extension.
  license_template = null

  # (Optional) Specifies if repository should be archived. Defaults to false.
  archived = false

  # (Optional) Set to true to archive instead of deleting on destroy.
  archive_on_destroy = true

  # (Optional) Configure Dependabot security alerts.
  vulnerability_alerts = var.repository.enable_vulnerability_alerts

  # (Optional) Set to true to always suggest updating pull request branches.
  allow_update_branch = true

  # (Optional) Require contributors to sign off on web-based commits. Defaults to false.
  # MAINTENANCE: true（厳格）/ IN_ACTIVE_DEVELOPMENT: false
  web_commit_signoff_required = local.is_maintenance

  # (Optional) Security and analysis configuration block.
  # GitHub Advanced Security
  dynamic "security_and_analysis" {
    for_each = var.repository.advanced_security.enable ? [1] : []

    content {
      # (Optional) Advanced security configuration block.
      advanced_security {
        # (Required) Set to enabled to enable; can be enabled or disabled.
        status = "enabled"
      }

      # (Optional) Secret scanning configuration block.
      secret_scanning {
        # (Required) Set to enabled to enable; can be enabled or disabled.
        status = "enabled"
      }

      # (Optional) Secret scanning push protection configuration block.
      secret_scanning_push_protection {
        # (Required) Set to enabled to enable; can be enabled or disabled.
        status = "enabled"
      }
    }
  }
}

# [Data Sources]
# Retrieves team and user data for environment reviewers configuration.
# 環境レビュアー設定のためのチーム・ユーザーデータを取得する。

data "github_team" "reviewers" {
  # refs: https://registry.terraform.io/providers/integrations/github/latest/docs/data-sources/team
  for_each = {
    for item in local.reviewer_teams : "${item.environment}-${item.team}" => item if item != null
  }

  slug = each.value.team
}

data "github_user" "reviewers" {
  # refs: https://registry.terraform.io/providers/integrations/github/latest/docs/data-sources/user
  for_each = {
    for item in local.reviewer_users : "${item.environment}-${item.user}" => item if item != null
  }

  username = each.value.user
}

# [Repository Environment]

# Manages a GitHub repository environment with reviewers and deployment policies.
# repositoryの環境(dev、stg、prod等)を管理する。レビュー必須設定やデプロイメントブランチポリシーを適用。

resource "github_repository_environment" "this" {
  # refs: https://registry.terraform.io/providers/integrations/github/latest/docs/resources/repository_environment
  depends_on = [github_repository.this, data.github_team.reviewers, data.github_user.reviewers]

  for_each = var.repository.environments

  # (Required) The name of the environment.
  environment = each.key

  # (Required) The repository of the environment.
  repository = github_repository.this.name

  # (Optional) Can repository admins bypass the environment protections. Defaults to true.
  # can_admins_bypass = true

  # (Optional) Whether or not a user who created the job is prevented from approving their own job. Defaults to false.
  # prevent_self_review = true

  # (Optional) Block for configuring review requirements.
  dynamic "reviewers" {
    for_each = each.value.reviewers

    content {
      # (Optional) Up to 6 IDs for teams who may review jobs that reference the environment.
      teams = try([for team in reviewers.value.teams : data.github_team.reviewers["${each.key}-${team}"].id], [])
      # (Optional) Up to 6 IDs for users who may review jobs that reference the environment.
      users = try([for user in reviewers.value.users : data.github_user.reviewers["${each.key}-${user}"].id], [])
    }
  }

  # (Optional) Block for deployment branch policy.
  deployment_branch_policy {
    # (Required) Whether only branches with branch protection rules can deploy to this environment.
    # only one of the following can be set to true:
    protected_branches = false
    # (Required) Whether only branches that match the specified name patterns can deploy to this environment.
    custom_branch_policies = true
  }
}

# [Repository Collaborators]

# Manages collaborator access to a GitHub repository for users and teams.
# repositoryへのユーザー・チーム単位のアクセス権限を管理する。

resource "github_repository_collaborators" "this" {
  # refs: https://registry.terraform.io/providers/integrations/github/latest/docs/resources/repository_collaborators
  depends_on = [github_repository.this]

  count = var.repository.collaborators.enabled ? 1 : 0

  # (Required) The GitHub repository.
  repository = github_repository.this.name

  # (Optional) List of users to grant access to the repository.
  dynamic "user" {
    for_each = toset(var.repository.collaborators.users)

    content {
      # (Required) The user to add to the repository as a collaborator.
      username = user.value.username
      # (Optional) Permission level for the collaborator. Valid options: pull, push, maintain, triage, admin, or custom repository role name. Defaults to push.
      permission = user.value.permission
    }
  }

  # (Optional) List of teams to grant access to the repository.
  dynamic "team" {
    for_each = toset(var.repository.collaborators.teams)

    content {
      # (Required) The GitHub team id or the GitHub team slug.
      team_id = team.value.slug
      # (Optional) Permission level for the team. Valid options: pull, triage, push, maintain, admin, or custom repository role name. Defaults to pull.
      permission = team.value.permission
    }
  }
}

# Manages Dependabot security updates for a GitHub repository.
# Dependabotによる脆弱性のあるパッケージの自動セキュリティアップデートを有効化する。
resource "github_repository_dependabot_security_updates" "this" {
  # refs: https://registry.terraform.io/providers/integrations/github/latest/docs/resources/repository_dependabot_security_updates
  depends_on = [github_repository.this]
  count      = var.repository.advanced_security.enable ? 1 : 0

  # (Required) The name of the GitHub repository.
  repository = github_repository.this.id

  # (Required) The state of the automated security fixes.
  enabled = true
}

# [Repository Topics]

# Manages topics for a GitHub repository displayed on the main page.
# repositoryのメインページに表示されるトピックタグを管理する。システム名を自動付与。
resource "github_repository_topics" "this" {
  # refs: https://registry.terraform.io/providers/integrations/github/latest/docs/resources/repository_topics
  depends_on = [github_repository.this]

  # (Required) The repository name.
  repository = github_repository.this.name

  # (Required) A list of topics to add to the repository.
  topics = concat(
    compact(var.repository.topics),
    compact([
      var.common.system,
    ])
  )
}

# [Branch]

# Creates environment-specific branches for the repository.
# 各環境(stg、prod等)に対応するブランチを作成する。prodはデフォルトブランチとして別途設定。
resource "github_branch" "this" {
  # refs: https://registry.terraform.io/providers/integrations/github/latest/docs/resources/branch
  depends_on = [github_repository.this]
  for_each   = toset([for environment in keys(var.repository.environments) : environment if environment != "prod"])

  # (Required) The GitHub repository name.
  repository = github_repository.this.name

  # (Required) The repository branch to create.
  branch = each.key
}

# Sets the default branch for the repository (derived from var.common.github.main_branch).
# デフォルトブランチをvar.common.github.main_branchに変更する。GitLab Flow/GitFeatureFlowの開発フローに合わせた設定。
resource "github_branch_default" "this" {
  # refs: https://registry.terraform.io/providers/integrations/github/latest/docs/resources/branch_default
  depends_on = [github_branch.this]

  # (Required) The GitHub repository.
  repository = github_repository.this.name

  # (Required) The branch (e.g. main).
  branch = var.common.github.main_branch

  # (Optional) Indicate if it should rename the branch rather than use an existing branch. Defaults to false.
  rename = true
}

# [Repository Autolink Reference]

# Manages autolink references for a GitHub repository.
# Issue番号やチケット番号を自動的に外部URLにリンクするAutolink設定を管理する。
resource "github_repository_autolink_reference" "this" {
  # refs: https://registry.terraform.io/providers/integrations/github/latest/docs/resources/repository_autolink_reference
  for_each = {
    for autolink in var.autolinks : autolink.key_prefix => autolink
    if autolink.enabled
  }

  # (Required) The repository of the autolink reference.
  repository = github_repository.this.name

  # (Required) This prefix appended by a number will generate a link any time it is found in an issue, pull request, or commit.
  key_prefix = each.value.key_prefix

  # (Required) The template of the target URL used for the links; must be a valid URL and contain <num> for the reference number.
  target_url_template = each.value.target_url_template

  # (Optional) Whether this autolink reference matches alphanumeric characters. If false, this autolink reference only matches numeric characters. Defaults to true.
  is_alphanumeric = true
}

# [Repository Environment Deployment Policy]

# Manages deployment branch policies for GitHub repository environments.
# 各環境にデプロイ可能なブランチのパターンを設定する。指定パターンに一致するブランチのみがデプロイ可能。

# refs: https://docs.github.com/en/rest/deployments/branch-policies?apiVersion=2022-11-28#create-a-deployment-branch-policy
resource "github_repository_environment_deployment_policy" "this" {
  # refs: https://registry.terraform.io/providers/integrations/github/latest/docs/resources/repository_environment_deployment_policy
  depends_on = [github_repository_environment.this]
  for_each = {
    for environment, value in var.repository.environments : environment => value
    if value.deployment_policy.enabled
  }

  # (Required) The repository of the environment.
  repository = github_repository.this.name

  # (Required) The name of the environment.
  environment = each.key

  # (Optional) The name pattern that branches must match in order to deploy to the environment. If not specified, tag_pattern must be specified.
  branch_pattern = each.value.deployment_policy.branch_pattern
}

# [Repository Custom Property]
# Manages custom properties for a GitHub repository.
# repositoryにカスタムプロパティを設定する。組織レベルで定義済みのプロパティに値を割り当て、repositoryの分類・管理に使用する。

resource "github_repository_custom_property" "this" {
  # refs: https://registry.terraform.io/providers/integrations/github/latest/docs/resources/repository_custom_property

  for_each = var.custom_properties != null ? { for prop in var.custom_properties : prop.property_name => prop } : {}

  # (Required) The repository of the custom property.
  repository = github_repository.this.name

  # (Required) Name of the custom property. Note that a prerequisite for this resource is that a custom property of this name has already been defined on the organization level.
  property_name = each.value.property_name

  # (Required) Type of the custom property. Can be one of single_select, multi_select, string, or true_false.
  property_type = each.value.property_type

  # (Required) Value of the custom property in the form of an array.
  property_value = each.value.property_value
}

# ============================================================================
# The following resources are commented out as there is no current use case.
# Uncomment and add corresponding variables as needed.
# 以下のリソースは現時点でユースケースがないためコメントアウト。
# 必要に応じてコメントを外し、対応するvariableを追加して使用してください。
# ============================================================================

# [Repository Collaborator (Singular)]
# Manages a single collaborator on a repository.
# repositoryへの個別コラボレーターのアクセス権限を管理する。github_repository_collaboratorsとは異なり1ユーザーずつ管理する。
# refs: https://registry.terraform.io/providers/integrations/github/latest/docs/resources/repository_collaborator
# Purpose: Add individual collaborators to a repository with specific permissions.
# 用途: 個別のコラボレーターをrepositoryに追加する場合に使用する。
# Commented out: Collaborator management is done via github_repository_collaborators which manages all collaborators at once.
# コメントアウト理由: コラボレーター管理はgithub_repository_collaboratorsで一括管理しているため不要。
#
# resource "github_repository_collaborator" "this" {
#   # refs: https://registry.terraform.io/providers/integrations/github/latest/docs/resources/repository_collaborator
#
#   # (Required) The GitHub repository.
#   repository = github_repository.this.name
#
#   # (Required) The user to add to the repository as a collaborator.
#   username = "some-user"
#
#   # (Optional) The permission of the outside collaborator. Must be one of pull, push, maintain, triage, admin, or custom role name. Defaults to push.
#   permission = "push"
#
#   # (Optional) Suppress plan diffs for triage and maintain permissions. Defaults to false.
#   permission_diff_suppression = false
# }

# [Repository Deploy Key]
# Manages deploy keys for a GitHub repository.
# repositoryのデプロイキーを管理する。CI/CDパイプラインやサーバーからのrepositoryアクセスに使用。
# refs: https://registry.terraform.io/providers/integrations/github/latest/docs/resources/repository_deploy_key
# Purpose: Add SSH deploy keys for automated repository access from CI/CD pipelines or servers.
# 用途: CI/CDパイプラインやサーバーからrepositoryにアクセスするためのSSHデプロイキーを追加する場合に使用する。
# Commented out: Deploy keys are not currently managed via Terraform.
# コメントアウト理由: 現時点ではデプロイキーをTerraformで管理していないため不要。
#
# resource "github_repository_deploy_key" "this" {
#   # refs: https://registry.terraform.io/providers/integrations/github/latest/docs/resources/repository_deploy_key
#
#   # (Required) Name of the GitHub repository.
#   repository = github_repository.this.name
#
#   # (Required) A title for the deploy key.
#   title = "CI Deploy Key"
#
#   # (Required) A SSH key.
#   key = "ssh-rsa AAAA..."
#
#   # (Required) A boolean qualifying the key to be either read only or read/write.
#   read_only = true
# }

# [Repository File]
# Manages files within a GitHub repository.
# repository内のファイルを管理する。設定ファイルやテンプレートファイルの自動配置に使用。
# refs: https://registry.terraform.io/providers/integrations/github/latest/docs/resources/repository_file
# Purpose: Manage specific files in a repository (e.g., configuration files, templates) via Terraform.
# 用途: repository内の特定ファイル(設定ファイル、テンプレート等)をTerraformで管理する場合に使用する。
# Commented out: Repository files are not currently managed via Terraform.
# コメントアウト理由: 現時点ではrepository内のファイルをTerraformで管理していないため不要。
#
# resource "github_repository_file" "this" {
#   # refs: https://registry.terraform.io/providers/integrations/github/latest/docs/resources/repository_file
#
#   # (Required) The repository to create the file in.
#   repository = github_repository.this.name
#
#   # (Required) The path of the file to manage.
#   file = ".github/CODEOWNERS"
#
#   # (Required) The file content.
#   content = "* @my-org/my-team"
#
#   # (Optional) The branch to commit to. Defaults to the default branch.
#   branch = null
#
#   # (Optional) The commit author name.
#   commit_author = null
#
#   # (Optional) The commit author email.
#   commit_email = null
#
#   # (Optional) The commit message.
#   commit_message = "Managed by Terraform"
#
#   # (Optional) Whether to overwrite existing files on create. Defaults to false.
#   overwrite_on_create = false
# }

# [Repository Milestone]
# Manages milestones for a GitHub repository.
# repositoryのマイルストーンを管理する。リリース計画やスプリントの目標管理に使用。
# refs: https://registry.terraform.io/providers/integrations/github/latest/docs/resources/repository_milestone
# Purpose: Create and manage milestones for tracking progress toward release goals.
# 用途: リリース目標に向けた進捗追跡のためにマイルストーンを作成・管理する場合に使用する。
# Commented out: Milestones are not currently managed via Terraform.
# コメントアウト理由: 現時点ではマイルストーンをTerraformで管理していないため不要。
#
# resource "github_repository_milestone" "this" {
#   # refs: https://registry.terraform.io/providers/integrations/github/latest/docs/resources/repository_milestone
#
#   # (Required) The owner of the GitHub Repository.
#   owner = "my-org"
#
#   # (Required) The name of the GitHub Repository.
#   repository = github_repository.this.name
#
#   # (Required) The title of the milestone.
#   title = "v1.0.0"
#
#   # (Optional) A description of the milestone.
#   description = "First major release"
#
#   # (Optional) The milestone due date. In yyyy-mm-dd format.
#   due_date = "2025-12-31"
#
#   # (Optional) The state of the milestone. Either open or closed. Default: open.
#   state = "open"
# }

# [Repository Pull Request]
# Manages pull requests for a GitHub repository.
# repositoryのプルリクエストを管理する。自動PRの作成に使用。
# refs: https://registry.terraform.io/providers/integrations/github/latest/docs/resources/repository_pull_request
# Purpose: Create pull requests programmatically for automated workflows.
# 用途: 自動化ワークフローの一部としてプルリクエストをプログラム的に作成する場合に使用する。
# Commented out: Pull requests are not currently created via Terraform.
# コメントアウト理由: 現時点ではTerraformでプルリクエストを作成していないため不要。
#
# resource "github_repository_pull_request" "this" {
#   # refs: https://registry.terraform.io/providers/integrations/github/latest/docs/resources/repository_pull_request
#
#   # (Required) Name of the base repository to retrieve the Pull Requests from.
#   base_repository = github_repository.this.name
#
#   # (Required) Name of the branch serving as the base of the Pull Request.
#   base_ref = "main"
#
#   # (Required) Name of the branch serving as the head of the Pull Request.
#   head_ref = "feature-branch"
#
#   # (Optional) Owner of the repository.
#   owner = null
#
#   # (Optional) The title of the Pull Request.
#   title = "Automated PR"
#
#   # (Optional) Body of the Pull Request.
#   body = "This PR was created by Terraform"
#
#   # (Optional) Controls whether the base repository maintainers can modify the Pull Request. Defaults to false.
#   maintainer_can_modify = false
# }

# [Repository Webhook]
# Manages webhooks for a GitHub repository.
# repositoryのWebhookを管理する。外部サービスへのイベント通知に使用。
# refs: https://registry.terraform.io/providers/integrations/github/latest/docs/resources/repository_webhook
# Purpose: Configure repository webhooks for event notifications to external services.
# 用途: 外部サービスへのイベント通知のためにrepositoryWebhookを設定する場合に使用する。
# Commented out: Repository webhooks are not currently managed via Terraform.
# コメントアウト理由: 現時点ではrepositoryのWebhookをTerraformで管理していないため不要。
#
# resource "github_repository_webhook" "this" {
#   # refs: https://registry.terraform.io/providers/integrations/github/latest/docs/resources/repository_webhook
#
#   # (Required) The repository of the webhook.
#   repository = github_repository.this.name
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
# }
