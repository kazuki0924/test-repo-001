# Cross-provider shared variable definitions
# Provider横断の共通variable定義
#
# This file is automatically symlinked to ALL infra modules, resource modules, and root modules
# across ALL providers (aws, github, etc.) when running terragrunt commands (e.g., `terragrunt run plan --all`).
# Changes to this file are reflected in every module. Do not manually copy — symlinks are created
# by terragrunt hooks in root.hcl.
#
# 当ファイルはterragruntコマンド実行時(e.g. `terragrunt run plan --all`)に全provider配下の
# infra module・resource module・root moduleにsymbolic linkが自動作成されるため、
# 手動でコピーして用意する必要はありません。
# オリジナルのファイルの変更が常に全てのmoduleに反映されます。
#
# Symlink targets:
#   infra/terraform/shared/variables_common.tf
#     -> infra/terraform/<provider>/environments/<env>/<module>/variables_common.tf  (root module)
#     -> infra/terraform/<provider>/modules/<module>/variables_common.tf             (infra module)
#     -> infra/terraform/<provider>/modules/resource/<type>/variables_common.tf      (resource module)

variable "common" {
  description = "全リソース共通で扱う値を入れるオブジェクト"
  sensitive   = false
  nullable    = true

  type = object({
    # システム名
    system = optional(string, "project-a")
    # 環境名
    env = optional(string, "dev")
    # Terraform Provider
    provider = optional(string, "aws")
    # モジュール名
    module = optional(string, "app")
    # 各種リソース名の先頭に付与する文字列
    prefix = optional(string, "project-a-dev-") # "dev"の部分はroot.hclで動的に指定される
    # 各種リソース名の末尾に付与する文字列
    suffix = optional(string, "") # terraform test時には"-delete-me"
    # repositoryのルートパス
    repo_root = optional(string, "~/project-a")

    # 全リソース共通で扱うGitHub関連の値
    github = optional(object({
      org                    = optional(string, "my-org")
      repo                   = optional(string, "project-a")
      main_branch            = optional(string, "prod")
      git_branching_strategy = optional(string, "GitLabFlow") # GitHubFlow, GitLabFlow, GitFeatureFlow, TrunkBased, gitflow, etc.
      # 開発期間中か後かで設定を切り替える為のフラグに使用
      # - IN_ACTIVE_DEVELOPMENT: 開発期間中向けでデリバリーを優先した設定群
      # - MAINTENANCE: 開発期間後(初回リリース以降、等)はDevSecOps成熟度モデルにおける最大レベルへの到達を目指した設定群
      phase = optional(string, "IN_ACTIVE_DEVELOPMENT")
    }), {})

    # 全リソース共通で扱うAWS関連の値
    aws = optional(object({
      region           = optional(string, "ap-northeast-1") # 東京
      secondary_region = optional(string, "us-east-1")      # 米国東部(バージニア北部)
      default_tags = optional(object({
        ManagedBy = optional(string, "terraform")
        # NOTE: null at plan time; injected by terragrunt via timestamp(). Managed by lifecycle.ignore_changes.
        # NOTE: plan時はnull。terragruntがtimestamp()経由で注入する。lifecycle.ignore_changesで管理。
        CreatedAt = optional(string)
        # NOTE: null at plan time; injected by terragrunt via formatdate(). Managed by lifecycle.ignore_changes.
        # NOTE: plan時はnull。terragruntがformatdate()経由で注入する。lifecycle.ignore_changesで管理。
        CreatedDate = optional(string)
        SystemName  = optional(string, "project-a")
        Env         = optional(string, "dev")
        Org         = optional(string, "my-org")
        Repo        = optional(string, "project-a")
      }), {})
    }), {})

    # 各種リソース共通で扱うterraformのデフォルト値
    terraform = optional(object({
      timeouts = optional(object({
        non-prod = optional(object({
          create = optional(string, "10m")
          update = optional(string, "20m")
          delete = optional(string, "5m")
        }), {})
        prod = optional(object({
          create = optional(string, "60m")
          update = optional(string, "60m")
          delete = optional(string, "60m")
        }), {})
      }), {})
    }), {})
  })

  validation {
    condition = contains([
      # 開発期間中
      "IN_ACTIVE_DEVELOPMENT",
      # 初回リリース以降
      "MAINTENANCE",
    ], var.common.github.phase)
    error_message = "common.github.phaseは次のいずれかを指定してください: IN_ACTIVE_DEVELOPMENT, MAINTENANCE"
  }

  default = {
    system    = "project-a"
    env       = "dev"
    provider  = "aws"
    module    = "app"
    prefix    = "project-a-dev-"
    suffix    = ""
    repo_root = "~/project-a"
  }
}

variable "secrets" {
  description = "全リソース共通で扱うシークレット群を入れるオブジェクト"
  sensitive   = true
  nullable    = true

  type = object({
    github = optional(object({
      # GITHUB_TOKEN
      # 以下のパターンでそれぞれ権限が異なる点に留意
      # - GitHub Actions内でデフォルトで適応されるToken (${{ secrets.GITHUB_TOKEN }})
      # - GitHub Appsから渡すInstallation Access Token
      # - GITHUB_TOKEN環境変数で渡すPersonal Access Token
      # - gh auth tokenで渡すToken
      # NOTE: null means "token not provided". The provider falls back to GITHUB_TOKEN env var or gh auth.
      # NOTE: nullは「トークン未提供」を意味する。providerはGITHUB_TOKEN環境変数またはgh authにフォールバックする。
      token = optional(string, null)
    }), {})
    cloudfront = optional(object({
      # refs: https://docs.aws.amazon.com/AmazonCloudFront/latest/DeveloperGuide/add-origin-custom-headers.html
      # CloudFrontのオリジンに渡すカスタムヘッダー
      # NOTE: null means "no custom header configured". An empty string would send an empty header value.
      # NOTE: nullは「カスタムヘッダー未設定」を意味する。空文字列だと空のヘッダー値が送信されてしまう。
      x_custom_header = optional(string, null)
    }), {})
  })

  default = {
    github = {
      token = null
    }
    cloudfront = {
      x_custom_header = null
    }
  }
}

variable "is_ci" {
  description = "GitHub Actionsでの実行の場合"
  sensitive   = false
  nullable    = true

  type = bool

  default = false
}

variable "is_test" {
  description = "terraform testでの実行の場合"
  sensitive   = false
  nullable    = true

  type = bool

  default = false
}
