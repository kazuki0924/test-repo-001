# Module-specific variable definitions for the "repository" module
# repositoryモジュール固有のvariable定義
#
# This file is automatically symlinked to the repository infra module and its root module
# when running terragrunt commands (e.g., `terragrunt run plan --all`).
# Changes to this file are reflected in the repository module only. Do not manually copy — symlinks
# are created by terragrunt hooks in root.hcl.
#
# Note: This file is NOT symlinked to resource modules (modules/resource/*/).
# Variables needed by resource modules must be defined in variables_github.tf instead.
#
# 当ファイルはterragruntコマンド実行時(e.g. `terragrunt run plan --all`)にrepositoryのinfra moduleと
# root moduleにsymbolic linkが自動作成されるため、手動でコピーして用意する必要はありません。
# オリジナルのファイルの変更がrepository moduleに自動的に反映されます。
#
# 注意: 当ファイルはresource module(modules/resource/*/)にはsymlinkされません。
# resource moduleで使用する変数はvariables_github.tfに定義してください。

variable "repository" {
  description = "GitHub Repository"
  sensitive   = false
  nullable    = false

  type = object({
    # refs: https://registry.terraform.io/providers/integrations/github/latest/docs/resources/repository
    # repository.auto.tfvarsにrepository.nameを設定すると、GitHubのrepository名を変更する事が出来る
    # NOTE: null means "use the current repository name without renaming". Setting a value renames the repository.
    # NOTE: nullは「現在のrepository名をそのまま使用する(リネームしない)」を意味する。値を設定するとrepositoryがリネームされる。
    name = optional(string, null)
    # NOTE: null means "use imported_description instead of managing description here".
    # NOTE: nullは「ここではdescriptionを管理せず、imported_descriptionの値を使用する」を意味する。
    description = optional(string, null)
    visibility  = optional(string, "private")
    # テンプレートrepositoryとして利用する場合
    is_template                 = optional(bool, false)
    allow_auto_merge            = optional(bool, true)
    enable_vulnerability_alerts = optional(bool, true)
    advanced_security = optional(object({
      enable = optional(bool, false)
    }), {})
    topics = optional(list(string), [
      "aws", "terraform", "terragrunt", "github-actions", "python"
    ])
    # teamの動作確認用:
    # teamの{name, id}一覧の取得:
    # gh api /orgs/${GH_OWNER}/teams | jq '.[] | {name, id}'
    # refs: https://registry.terraform.io/providers/integrations/github/latest/docs/resources/repository_environment
    environments = optional(object({
      prod = optional(object({
        reviewers = optional(object({
          # username
          users = optional(set(string), [])
          # slug
          teams = optional(set(string), [])
        }), {})
        deployment_policy = optional(object({
          enabled        = optional(bool, false)
          branch_pattern = optional(string, "feat/*|fix/*|dev|stg|prod")
        }), {})
      }), {})
      stg = optional(object({
        reviewers = optional(object({
          # username
          users = optional(set(string), [])
          # slug
          teams = optional(set(string), [])
        }), {})
        deployment_policy = optional(object({
          enabled        = optional(bool, false)
          branch_pattern = optional(string, "feat/*|fix/*|dev|stg")
        }), {})
      }), {})
      dev = optional(object({
        # refs:
        # - https://registry.terraform.io/providers/integrations/github/latest/docs/data-sources/team
        # - https://registry.terraform.io/providers/integrations/github/latest/docs/data-sources/user
        reviewers = optional(object({
          # username
          users = optional(set(string), [])
          # slug
          teams = optional(set(string), [])
        }), {})
        # refs:
        # - https://docs.github.com/en/rest/deployments/branch-policies?apiVersion=2022-11-28#create-a-deployment-branch-policy
        # - https://registry.terraform.io/providers/integrations/github/latest/docs/resources/repository_environment_deployment_policy
        deployment_policy = optional(object({
          enabled        = optional(bool, false)
          branch_pattern = optional(string, "feat/*|fix/*|dev")
        }), {})
      }), {})
    }), {})
    # refs: https://docs.github.com/en/enterprise-cloud@latest/organizations/managing-user-access-to-your-organizations-repositories/managing-repository-roles/repository-roles-for-an-organization
    collaborators = optional(object({
      enabled = optional(bool, true)
      users = optional(list(object({
        # (Required) GitHub username.
        username = optional(string, "username")
        # (Optional) Permission level. Valid values: push, admin.
        permission = optional(string, "push")
      })), [])
      teams = optional(list(object({
        # (Required) Team slug.
        slug = optional(string, "my-team")
        # (Optional) Permission level. Valid values: push, admin.
        permission = optional(string, "push")
      })), [])
    }), {})
  })

  validation {
    condition = length(var.repository.collaborators.users) > 0 ? alltrue([for collaborator in var.repository.collaborators.users : contains([
      # Write権限
      "push",
      # Admin権限
      "admin"
      # 以下は利用する場合に追加
      # pull, maintain, triage,
    ], collaborator.permission)]) : true
    error_message = "repository.collaborators.users[*].permissionは次のいずれかを指定してください: push, admin"
  }

  validation {
    condition = length(var.repository.collaborators.teams) > 0 ? alltrue([for team in var.repository.collaborators.teams : contains([
      # Write権限
      "push",
      # Admin権限
      "admin"
      # 以下は利用する場合に追加
      # pull, maintain, triage,
    ], team.permission)]) : true
    error_message = "repository.collaborators.teams[*].permissionは次のいずれかを指定してください: push, admin"
  }

  default = {
    visibility = "private"
  }
}

variable "imported_description" {
  # デフォルトではrepositoryのdescriptionはterraform構成管理下から外し、手動での設定されたこの値を使用する
  # 環境変数 GH_TERRAFORM_REPOSITORY_IMPORT_EXISTING_DESCRIPTION=false でterraformでdescriptionの値の管理を行う
  description = "Imported GitHub Repository Description"
  sensitive   = false
  nullable    = false

  type = string

  default = "repository description"
}

variable "is_repository_import_self" {
  description = "GitHub Repositoryリソースが新規作成とするか、自身をimportするか"
  # NOTE: 新規作成はterraform testや実機での動作確認等の目的で行う
  sensitive = false
  nullable  = false

  type = bool

  default = true
}

variable "autolinks" {
  description = "GitHub Repository Autolinks"
  sensitive   = false
  nullable    = false

  type = list(object({
    enabled             = optional(bool, false)
    key_prefix          = optional(string, "TICKET-")
    target_url_template = optional(string, "https://example.com/TICKET?query=<num>")
    is_alphanumeric     = optional(bool, false)
  }))

  default = [
    {
      enabled             = false
      key_prefix          = "TICKET-"
      target_url_template = "https://example.com/TICKET?query=<num>"
      is_alphanumeric     = false
    }
  ]
}

# 登録するRepository Variables/Environment Variables
# - 基本的にGitHub Actionsで使う非シークレットな値はRepository Variablesとして登録する
# - 以下の問題を回避する為、基本的にEnvironment Variablesは使用しない方針とする
# - ref: https://github.com/orgs/community/discussions/36919
#   - GitHubの仕様でGitHub Environment Variablesを参照した場合、GitHub Actions Deploymentsが作成されてしまう
#   - 各種CIがAWS_ACCOUNT_IDなどのEnvironment Variablesを参照する度にDeploymentsが作成されてしまい、その度にPRにDeployments作成のメッセージが表示される為、PRレビューのメッセージが埋もれてしまう
#   - Deploymentsに承認フローを設定している場合、Deploymentsが作成される度に承認ボタンを押す必要がある
#   - その結果、Deployをする為に承認ボタンを何十回も押す必要が出てきてしまう
variable "github_actions" {
  description = "GitHub Actions"
  sensitive   = false
  nullable    = true

  type = object({
    # Note: GITHUB_ がprefixのVariables/Secretsを登録しようとするとエラーになる
    variables = optional(object({
      repository = optional(map(string), {})
      environment = optional(object({
        prod = optional(map(string), {})
        stg  = optional(map(string), {})
        dev  = optional(map(string), {})
        sdbx = optional(map(string), {})
      }), {})
    }), {})
    # sensitive = trueの値はresourceのkeyとして使えないため、こちらで扱う
    secrets_keys = optional(object({
      repository = optional(set(string), [])
      environment = optional(object({
        prod = optional(map(string), {})
        stg  = optional(map(string), {})
        dev  = optional(map(string), {})
      }), {})
    }), {})
    repository_access_level = optional(object({
      enabled      = optional(bool, false)
      access_level = optional(string, "none")
    }), {})
    repository_permissions = optional(object({
      enabled = optional(bool, false)
    }), {})
  })

  validation {
    condition = contains([
      # 他のrepositoryからの参照不可
      "none",
      # organization内で参照可
      "organization",
    ], var.github_actions.repository_access_level.access_level)
    error_message = "github_actions.access_levelは次のいずれかを指定してください: none, organization"
  }

  default = {
    repository_access_level = {
      access_level = "none"
    }
  }
}

variable "github_actions_secrets" {
  description = "GitHub Actions Secrets"
  sensitive   = true
  nullable    = false

  type = object({
    repository = optional(map(string), {})
    environment = optional(object({
      prod = optional(map(string), {})
      stg  = optional(map(string), {})
      dev  = optional(map(string), {})
      sdbx = optional(map(string), {})
    }), {})
  })

  default = {
    repository = {
      "EXAMPLE_SECRET" = "example-value"
    }
  }
}

variable "github_apps" {
  description = "GitHub Apps"
  sensitive   = false
  nullable    = false

  type = list(object({
    # (Required) Name of the GitHub App.
    name = optional(string, "my-app")
    # (Required) Installation ID of the GitHub App.
    installation_id = optional(string, "123456")
  }))

  default = [
    {
      name            = "xev-vpp-cicd"
      installation_id = "994178"
    }
  ]
}

# refs: https://docs.github.com/en/enterprise-cloud@latest/repositories/configuring-branches-and-merges-in-your-repository/managing-rulesets/about-rulesets
variable "rulesets" {
  description = "GitHub Repository rulesets"
  sensitive   = false
  nullable    = false

  type = object({
    # ブランチ命名規則
    branch_name_patterns = optional(object({
      enabled  = optional(bool, false)
      name     = optional(string, "branch-name-patterns-git-feature-flow")
      operator = optional(string, "regex")
      pattern  = optional(string, "^(build/|chore/|ci/|docs/|feat/|fix/|perf/|refactor/|revert/|style/|test/)\\w[\\w-]+$")
    }), {})
    # セマンティックバージョニングのタグ命名規則
    # refs:
    # - https://semver.org/
    # - https://github.com/googleapis/release-please
    semver_tag_patterns = optional(object({
      enabled  = optional(bool, false)
      name     = optional(string, "semver-tags")
      operator = optional(string, "regex")
      pattern  = optional(string, "^v(0|[1-9]\\d*)\\.(0|[1-9]\\d*)\\.(0|[1-9]\\d*)$")
    }), {})
    # Conventional Commitsフォーマットの強制
    # refs: https://www.conventionalcommits.org/en/v1.0.0/
    conventional_commits = optional(object({
      enabled  = optional(bool, false)
      name     = optional(string, "conventionalcommit")
      operator = optional(string, "regex")
      # refs: https://gist.github.com/donhector/9b4139f1db682a77c9cdd3110e259505#file-conventional-commit-regex-md
      pattern = optional(string, "^(build|chore|ci|docs|feat|fix|perf|refactor|revert|style|test)(\\(\\w+((,|\\/|\\\\)?\\s?\\w+)+\\))?!?: [\\S ]{1,99}[^\\.]$")
    }), {})
    branch_protection = optional(object({
      dev = optional(object({
        enabled                         = optional(bool, false)
        required_deployments            = optional(list(string), [])
        required_approving_review_count = optional(number, 1)
        required_status_checks = optional(object({
          enabled  = optional(bool, false)
          contexts = optional(list(string), [])
        }), {})
      }), {})
      stg = optional(object({
        enabled                         = optional(bool, true)
        required_deployments            = optional(list(string), [])
        required_approving_review_count = optional(number, 1)
        required_status_checks = optional(object({
          enabled  = optional(bool, false)      # TBD
          contexts = optional(list(string), []) # TBD
        }), {})
      }), {})
      prod = optional(object({
        enabled                         = optional(bool, true)
        required_deployments            = optional(list(string), ["stg"])
        required_approving_review_count = optional(number, 2)
        required_status_checks = optional(object({
          enabled  = optional(bool, false)      # TBD
          contexts = optional(list(string), []) # TBD
        }), {})
      }), {})
    }), {})
  })

  default = {
    branch_name_patterns = {
      enabled = false
    }
    semver_tag_patterns = {
      enabled = false
    }
    conventional_commits = {
      enabled = false
    }
    branch_protection = {
      dev = {
        enabled = false
      }
    }
  }
}

variable "issue_labels" {
  # .github/issue-labeler.ymlからパースされたIssueラベルの一覧
  # scripts/bash/terraform/parse_issue_labeler_yml.shで生成されたJSONをterragruntのrun_cmd経由で渡す
  #
  # Example usage in terragrunt:
  #   issue_labels = jsondecode(run_cmd("--terragrunt-quiet", "bash", "-c",
  #     "'${get_repo_root()}/scripts/bash/terraform/parse_issue_labeler_yml.sh' '${get_repo_root()}/.github/issue-labeler.yml'"
  #   ))
  description = "Issue labels parsed from .github/issue-labeler.yml"
  sensitive   = false
  nullable    = false

  type = list(object({
    # (Required) The name of the label.
    name = string
    # (Required) A 6-character hex code, without the leading #, identifying the color.
    color = string
    # (Optional) A short description of the label.
    description = optional(string, "")
  }))

  default = []
}

variable "custom_properties" {
  description = "GitHub Repository Custom Properties"
  # repositoryにカスタムプロパティを設定する。組織レベルで定義済みのプロパティに値を割り当て、repositoryの分類・管理に使用する。
  sensitive = false
  nullable  = true

  type = list(object({
    # (Required) Name of the custom property. Note that a prerequisite for this resource is that a custom property of this name has already been defined on the organization level.
    property_name = string
    # (Required) Type of the custom property. Can be one of single_select, multi_select, string, or true_false.
    property_type = string
    # (Required) Value of the custom property in the form of an array.
    property_value = list(string)
  }))

  default = null
}

variable "is_organization_repo" {
  description = "リポジトリがorganization配下かpersonal(user)配下かを判定するフラグ"
  # gh repo view --json owner --jq '.owner.type' の結果が "Organization" なら true、"User" なら false
  # リポジトリがGitHub上に存在しない場合は false
  sensitive = false
  nullable  = false

  type = bool

  default = false
}

variable "is_owner" {
  # e.g. 一時的にOwner権限を付与してもらい、一気に複数repositoryに対してGitHub Appのインストールを行う場合に使用する
  description = "Owner権限がある場合"
  sensitive   = false
  nullable    = false

  type = bool

  default = false
}
