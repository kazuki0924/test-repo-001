# root.hcl
#
# 共通terragrunt.hcl — the single source of truth for all Terragrunt-managed modules.
#
# ============================================================================
# Philosophy
# ============================================================================
#
# This file exists to solve two competing goals:
#
#   1. Keep things DRY — eliminate boilerplate that is identical across every
#      environment and every module (versions.tf, provider.tf, variables, etc.).
#      When a value or file is the same everywhere, define it once here and
#      distribute it automatically.
#
#   2. Keep things simple — avoid "magic" abstractions. Every module should
#      still look and feel like normal Terraform when you open it in an editor.
#      Shared files arrive via plain symlinks (not code generation or deep
#      inheritance chains), so `terraform validate`, linters, and IDE
#      autocompletion all work out of the box.
#
# In practice this means:
#
#   - Context is derived, not configured. The environment name, module name,
#     and provider are all inferred from the directory path. Adding a new
#     environment or module requires no changes here — just create the right
#     directory and a minimal terragrunt.hcl that includes this file.
#
#   - Shared files are symlinked, not copied. Terragrunt hooks create symlinks
#     from a single source file (e.g. infra/terraform/shared/variables_common.tf)
#     into every module that needs it. Edit the source once and every module
#     picks up the change on the next `terragrunt init`.
#
#   - Generated files are kept to the minimum. Only files that genuinely vary
#     per-provider (versions.tf with provider-specific version pins) are
#     rendered from templates. Everything else is a symlink or a plain file.
#
#   - Common inputs are assembled centrally. Tags, prefixes, environment
#     metadata, and AWS account details are computed once here and passed as a
#     single `common` input object. Modules never need to re-derive this
#     information themselves.
#
# The goal is: a developer adding a new module should only need to write the
# actual resource definitions. Everything else — backend, providers, common
# variables, common locals, common data sources — is handled by this file.
#
# ============================================================================
# Glossary
# ============================================================================
#
# root module:     モジュール群を呼び出すためのモジュール。親モジュール。環境ごとに分けられる
#                  Lives under environments/<env>/<module>/. Terragrunt generates most files here.
# infra module:    root moduleから呼び出されるモジュール。子モジュール。複数のリソースを群としてまとめて管理する。
#                  tfstateはinfra module単位で切り分けられる
#                  Lives under modules/<module>/. Contains the actual resource definitions.
# resource module: 孫モジュール。複数のinfra moduleから呼び出されるモジュール。
#                  infra moduleより細かいリソース群をまとめて管理し、必要に応じて複数のinfra moduleから呼び出される
#                  Lives under modules/resource/<type>/. Reusable, fine-grained resource groups.
#
# ============================================================================
# How to use
# ============================================================================
#
# In a root module directory, run:
#   $ terragrunt init --backend-bootstrap
#
# This will:
#   1. Create the S3 tfstate backend bucket (if it doesn't exist)
#   2. Generate versions.tf from the provider-specific template
#   3. Create symlinks for all shared .tf files (variables, locals, data, provider)
#   4. Run `terraform init` with the generated backend configuration

# ============================================================================
# Locals — derived context
# ============================================================================
#
# Everything below is computed from the directory path and environment. This is
# the core of the "derive, don't configure" approach: adding a new environment
# or module requires zero changes here because the values are inferred from
# where `terragrunt` is invoked.

locals {
  # システム名
  system = get_env("SYSTEM_NAME", "project-a")
  # repository名
  repo = run_cmd(
    "--terragrunt-quiet",
    "bash",
    "-c",
    "gh repo view --json name --jq '.name'"
  )
  # repositoryのオーナー(organization)
  # GH_ORG環境変数で上書き可能。リポジトリオーナーとは異なるOrganizationにデプロイする場合に使用する。
  org = get_env("GH_ORG", run_cmd(
    "--terragrunt-quiet",
    "bash",
    "-c",
    "gh repo view --json owner --jq '.owner.login'"
  ))
  # メインブランチ名
  main_branch = run_cmd(
    "--terragrunt-quiet",
    "bash",
    "-c",
    "git symbolic-ref refs/remotes/origin/HEAD | cut -f4 -d/"
  )
  # --- Path-based context derivation ---
  # The directory structure encodes environment, provider, and module name:
  #   infra/terraform/<provider>/environments/<env>/<module>/
  # We parse the invocation path to extract these values automatically.
  # This convention means no manual "env = dev" declarations are needed.

  # レポジトリルートディレクトリの絶対パス e.g. ~/project-a
  repo_root = get_repo_root()
  # 実行元となるroot moduleの絶対パス e.g. ~/project-a/infra/terraform/aws/environments/dev/init
  root_module = get_original_terragrunt_dir()
  # レポジトリルートディレクトリからroot moduleへの絶対パス e.g. infra/terraform/aws/environments/dev/init
  abspath_to_root_module_from_repo_root = trimprefix(local.root_module, "${local.repo_root}/")
  # モジュール名 e.g. init, app, db, storage, etc.
  module = basename(local.abspath_to_root_module_from_repo_root)
  # 環境名 e.g. dev, stg, prod, etc.
  env = basename(trimsuffix(local.abspath_to_root_module_from_repo_root, local.module))
  # terraform provider名 e.g. aws, github, etc.
  tf_provider = basename(trimsuffix(local.abspath_to_root_module_from_repo_root, "environments/${local.env}/${local.module}"))
  # --- Resource naming components ---
  # All resources follow: ${prefix}${resource_prefix}${name_short}${suffix}
  # The prefix and suffix are assembled here; resource_prefix and name_short
  # are defined per-resource in each module's variable files.

  # 接頭辞 e.g. project-a-dev-
  prefix = "${local.system}-${local.env}-"
  # 接尾辞 e.g. -delete-me(terraform test用)
  suffix = ""
  # 実行日時(timestamp)
  created_at = timestamp()
  # 実行日("YYYY-MM-DD")
  created_date = formatdate("YYYY-MM-DD", timestamp())

  # --- Tool version pinning ---
  # Versions are read from environment variables (set via .env.tool-versions)
  # so that devcontainer, CI, and local development all use the same versions.
  # ツールのバージョン指定
  # devcontainer, GitHub Actionsでは"~/.bashrc"で"source .env.tool-versions"を行って以下の環境変数を読み込んで指定する
  versions = {
    terragrunt = get_env("TERRAGRUNT_VERSION")
    terraform  = get_env("TERRAFORM_VERSION")
    terraform_provider = {
      cloud = {
        aws    = get_env("TERRAFORM_PROVIDER_AWS_VERSION")
        github = get_env("TERRAFORM_PROVIDER_GITHUB_VERSION")
      }
      # refs: https://registry.terraform.io/search/providers?category=utility&namespace=hashicorp
      utility = {
        local    = get_env("TERRAFORM_PROVIDER_LOCAL_VERSION")
        null     = get_env("TERRAFORM_PROVIDER_NULL_VERSION")
        random   = get_env("TERRAFORM_PROVIDER_RANDOM_VERSION")
        external = get_env("TERRAFORM_PROVIDER_EXTERNAL_VERSION")
        assert   = get_env("TERRAFORM_PROVIDER_ASSERT_VERSION")
      }
    }
  }

  # --- Provider-specific configuration ---
  # awsの設定
  aws = {
    account_id       = run_cmd("--terragrunt-quiet", "aws", "sts", "get-caller-identity", "--query", "Account", "--output", "text")
    region           = get_env("AWS_DEFAULT_REGION", "ap-northeast-1") # 東京リージョン
    secondary_region = get_env("AWS_SECONDARY_REGION", "us-east-1")    # 米国東部(バージニア北部)
  }

  # githubの設定
  github = {
    oidc = {
      provider = get_env("GH_OIDC_PROVIDER", "token.actions.githubusercontent.com")
    }
    iam_role = {
      resource_prefix = "iamr-"
      name_short      = "github-actions"
    }
  }

  # --- Backend configuration ---
  # tfstate is isolated per module: <provider>/<env>/<module>/terraform.tfstate
  # This keeps blast radius small — each module has its own state file.
  # tfstate backend用のS3の設定
  backend = {
    s3 = {
      resource_prefix = "s3-"
      name_short      = "tfstate"
    }
    key_prefix = "${local.tf_provider}/${local.env}/${local.module}" # e.g. aws/dev/init, aws/dev/app, etc.
    key        = "terraform.tfstate"
  }

  tfstate_backend_s3_name = "${local.prefix}${local.backend.s3.resource_prefix}${local.backend.s3.name_short}"

  # --- Relative path calculations ---
  # Symlinks require relative paths (not absolute) so that the repository is
  # portable across machines. These paths are computed for every combination of
  # source → target that the symlink hooks below need.

  # root moduleからrepositoryルートディレクトリへの相対パス
  relpath_to_repo_root_from_root_module = get_path_to_repo_root()
  # root moduleのterraform testディレクトリからrepositoryルートディレクトリへの相対パス
  relpath_to_repo_root_from_root_module_tests = "../${get_path_to_repo_root()}"
  # infra moduleからrepositoryルートディレクトリへの相対パス
  relpath_to_repo_root_from_infra_module = trimprefix(get_path_to_repo_root(), "../")
  # infra moduleのterraform testディレクトリからrepositoryルートディレクトリへの相対パス
  relpath_to_repo_root_from_infra_module_tests = get_path_to_repo_root()

  # resource moduleからrepositoryルートディレクトリへの相対パス
  relpath_to_repo_root_from_resource_module = "../${get_path_to_repo_root()}"
  # resource moduleのterraform testディレクトリからrepositoryルートディレクトリへの相対パス
  relpath_to_repo_root_from_resource_module_tests = "../../${get_path_to_repo_root()}"

  # root moduleディレクトリからinfra moduleディレクトリへの相対パス
  relpath_to_infra_module_from_root_module = run_cmd(
    "--terragrunt-quiet",
    "realpath",
    "--canonicalize-missing",
    "--relative-to",
    "infra/terraform/${local.tf_provider}/environments/${local.env}/${local.module}",
    "infra/terraform/${local.tf_provider}/modules/${local.module}",
  )

  # root moduleディレクトリからinfra/terraform/<provider>/sharedディレクトリへの相対パス
  relpath_to_provider_shared_from_root_module = run_cmd(
    "--terragrunt-quiet",
    "realpath",
    "--canonicalize-missing",
    "--relative-to",
    "infra/terraform/${local.tf_provider}/environments/${local.env}/${local.module}",
    "infra/terraform/${local.tf_provider}/shared",
  )

  # root moduleのterraform testディレクトリからinfra/terraform/<provider>/sharedディレクトリへの相対パス
  relpath_to_provider_shared_from_root_module_tests = run_cmd(
    "--terragrunt-quiet",
    "realpath",
    "--canonicalize-missing",
    "--relative-to",
    "infra/terraform/${local.tf_provider}/environments/${local.env}/${local.module}/tests",
    "infra/terraform/${local.tf_provider}/shared",
  )

  # infra moduleディレクトリからinfra/terraform/<provider>/sharedディレクトリへの相対パス
  relpath_to_provider_shared_from_infra_module = run_cmd(
    "--terragrunt-quiet",
    "realpath",
    "--canonicalize-missing",
    "--relative-to",
    "infra/terraform/${local.tf_provider}/modules/${local.module}",
    "infra/terraform/${local.tf_provider}/shared",
  )

  # infra moduleのterraform testディレクトリからinfra/terraform/<provider>/sharedディレクトリへの相対パス
  relpath_to_provider_shared_from_infra_module_tests = run_cmd(
    "--terragrunt-quiet",
    "realpath",
    "--canonicalize-missing",
    "--relative-to",
    "infra/terraform/${local.tf_provider}/modules/${local.module}/tests",
    "infra/terraform/${local.tf_provider}/shared",
  )

  # refs: https://docs.github.com/en/actions/writing-workflows/choosing-what-your-workflow-does/store-information-in-variables#default-environment-variables
  is_ci = get_env("CI", "false") # In GitHub Actions, this is always set to true
}

# ============================================================================
# Inputs — the single "common" object passed to every module
# ============================================================================
#
# Instead of scattering var.env, var.system, var.prefix across dozens of
# variable declarations, we assemble one `var.common` object here. Modules
# receive all shared context through this single variable, which:
#   - Eliminates the need for each module to declare its own env/system/prefix vars
#   - Guarantees consistency (every module sees the same values)
#   - Keeps module interfaces clean — module-specific inputs are separate

inputs = {
  common = {
    system    = local.system
    env       = local.env
    provider  = local.tf_provider
    module    = local.module
    prefix    = local.prefix
    suffix    = local.suffix
    repo_root = local.repo_root
    github = {
      org                    = local.org
      repo                   = local.repo
      main_branch            = local.main_branch
      git_branching_strategy = get_env("GIT_BRANCHING_STRATEGY", "GitLabFlow")  # GitHubFlow, GitLabFlow, GitFeatureFlow, TrunkBased, gitflow, etc.
      phase                  = get_env("GITHUB_PHASE", "IN_ACTIVE_DEVELOPMENT") # 開発期間中か後かで設定を切り替える為のフラグ
    }
    aws = merge(
      local.aws, {
        default_tags = {
          ManagedBy   = "terraform"
          CreatedAt   = local.created_at
          CreatedDate = local.created_date
          SystemName  = local.system
          Env         = local.env
          Org         = local.org
          Repo        = local.repo
        }
    })
  }

  is_ci = local.is_ci
}

# ============================================================================
# Version constraints
# ============================================================================

terraform_version_constraint  = "~> ${local.versions.terraform}"
terragrunt_version_constraint = "~> ${local.versions.terragrunt}"

# ============================================================================
# Remote state — S3 backend (auto-created by Terragrunt, then managed by TF)
# ============================================================================
#
# Terragrunt bootstraps the S3 bucket on first `terragrunt init`. After that,
# the init module imports the bucket and manages it as a normal Terraform
# resource (with versioning, encryption, access logging, etc.). The skip_*
# flags below tell Terragrunt to create a bare bucket and leave the hardening
# to Terraform — this avoids configuration drift between what Terragrunt
# creates and what Terraform expects to manage.
#
# refs: https://terragrunt.gruntwork.io/docs/reference/config-blocks-and-attributes/#remote_state
# terragruntでtfstate backend用S3を作成し、その後にinit moduleにimportしてterraformで管理する
remote_state {
  backend      = "s3"
  disable_init = false
  generate = {
    path      = "${local.root_module}/backend.tf"
    if_exists = "overwrite_terragrunt"
  }
  config = {
    region       = local.aws.region
    encrypt      = true
    bucket       = local.tfstate_backend_s3_name
    use_lockfile = true
    key          = "${local.backend.key_prefix}/${local.backend.key}"
    # 以下はterraformを使って作成・管理する為、terragruntでは作成しない
    # accesslogging_bucketも同様
    skip_bucket_versioning             = true
    skip_bucket_ssencryption           = true
    skip_bucket_root_access            = true
    skip_bucket_enforced_tls           = true
    skip_bucket_public_access_blocking = true
  }
}

# ============================================================================
# Generated files — versions.tf
# ============================================================================
#
# versions.tf is the one file that genuinely needs code generation (not just a
# symlink) because it contains provider-specific version pins that differ
# between aws/ and github/. A single .tftpl template is rendered with the
# current versions from .env.tool-versions into both the root module and its
# corresponding infra module.

# [versions.tf]
# terragrunt実行時にroot moduleにversions.tfを配置
# e.g. infra/terraform/aws/shared/templatefile/versions.tf.tftpl -> infra/terraform/aws/environments/dev/init/versions.tf
generate "versions_tf_from_provider_shared_to_root_module" {
  path      = "${local.root_module}/versions.tf"
  if_exists = "overwrite_terragrunt"
  contents = templatefile("${get_repo_root()}/infra/terraform/${local.tf_provider}/shared/templatefile/versions.tf.tftpl", {
    terraform_version                   = local.versions.terraform
    terraform_provider_main_version     = local.versions.terraform_provider.cloud[local.tf_provider]
    terraform_provider_local_version    = local.versions.terraform_provider.utility.local
    terraform_provider_null_version     = local.versions.terraform_provider.utility.null
    terraform_provider_random_version   = local.versions.terraform_provider.utility.random
    terraform_provider_external_version = local.versions.terraform_provider.utility.external
    terraform_provider_assert_version   = local.versions.terraform_provider.utility.assert
  })
}

# infra moduleにversions.tfを配置
# e.g. infra/terraform/aws/shared/templatefile/versions.tf.tftpl -> infra/terraform/aws/modules/init/versions.tf
generate "versions_tf_from_provider_shared_to_infra_module" {
  path      = "${local.relpath_to_infra_module_from_root_module}/versions.tf"
  if_exists = "overwrite_terragrunt"
  contents = templatefile("${get_repo_root()}/infra/terraform/${local.tf_provider}/shared/templatefile/versions.tf.tftpl", {
    terraform_version                   = local.versions.terraform
    terraform_provider_main_version     = local.versions.terraform_provider.cloud[local.tf_provider]
    terraform_provider_local_version    = local.versions.terraform_provider.utility.local
    terraform_provider_null_version     = local.versions.terraform_provider.utility.null
    terraform_provider_random_version   = local.versions.terraform_provider.utility.random
    terraform_provider_external_version = local.versions.terraform_provider.utility.external
    terraform_provider_assert_version   = local.versions.terraform_provider.utility.assert
  })
}

# ============================================================================
# Symbolic links — the heart of the DRY strategy
# ============================================================================
#
# The hooks below create symlinks from shared source files into every root
# module and infra module directory. This is the primary mechanism for
# eliminating boilerplate:
#
#   Source (single file)                        → Symlinked into every module
#   ─────────────────────────────────────────   ──────────────────────────────
#   shared/variables_common.tf                  → root module + infra module
#   shared/locals_common.tf                     → root module + infra module
#   shared/data_common.tf                       → root module + infra module
#   <provider>/shared/variables_<provider>.tf   → root module + infra module
#   <provider>/shared/variables_<module>.tf     → root module + infra module (if exists)
#   <provider>/shared/provider.tf               → root module + infra module
#   <provider>/shared/templatefile/<mod>/main.tf.tftpl    → root module (as main.tf)
#   <provider>/shared/templatefile/<mod>/outputs.tf.tftpl → root module (as outputs.tf)
#
# Why symlinks instead of code generation or copy?
#   - Symlinks are transparent: `ls -la` shows exactly where a file comes from
#   - IDE/editor autocompletion and linters work because the files are real .tf
#   - Changes to a shared file are immediately visible everywhere — no
#     regeneration step needed
#   - Simpler to reason about than Terragrunt's deep merge or include chains
#
# All hooks run on "terragrunt-read-config" so they execute early, before
# any terraform command. Errors are suppressed (>/dev/null 2>&1) because some
# symlink targets may not exist yet for newly scaffolded modules.
#
# [Symbolic links]
# terragrunt.hclをimportするmoduleに対して、./infra/terraform/shared配下の共通terraformファイルをシンボリックリンクで配置する
# (同じような中身のvariables.tfが各所に配置されている場合に多々起きる更新漏れへの対策)

terraform {
  # [main.tf]
  # infra/terraform/<provider>/shared/main.tfをroot moduleにシンボリックリンクで配置する
  # linter、editorエラーを回避するために.tftplファイルにする
  # e.g. infra/terraform/aws/shared/templatefile/init/main.tf.tftpl -> infra/terraform/aws/environments/dev/init/main.tf
  after_hook "symlink_main_tf_from_provider_shared_to_root_module" {
    commands = ["terragrunt-read-config"]
    execute = [
      "bash",
      "-c",
      "ln -sf '${local.relpath_to_repo_root_from_root_module}/infra/terraform/${local.tf_provider}/shared/templatefile/${local.module}/main.tf.tftpl' '${local.root_module}/main.tf' >/dev/null 2>&1"
    ]
  }

  # [outputs.tf]
  # infra/terraform/<provider>/shared/templatefile/<module>/outputs.tf.tftplをroot moduleにシンボリックリンクで配置する
  # outputブロックはmain.tfから分離して専用ファイルに配置する
  # e.g. infra/terraform/aws/shared/templatefile/dns/outputs.tf.tftpl -> infra/terraform/aws/environments/platform/dns/outputs.tf
  after_hook "symlink_outputs_tf_from_provider_shared_to_root_module" {
    commands = ["terragrunt-read-config"]
    execute = [
      "bash",
      "-c",
      "ln -sf '${local.relpath_to_repo_root_from_root_module}/infra/terraform/${local.tf_provider}/shared/templatefile/${local.module}/outputs.tf.tftpl' '${local.root_module}/outputs.tf' >/dev/null 2>&1"
    ]
  }

  # [variables_common.tf]
  # infra/terraform/shared配下のvariables_common.tfをroot moduleにシンボリックリンクで配置する
  # e.g. infra/terraform/shared/variables_common.tf -> infra/terraform/aws/environments/dev/init/variables_common.tf
  after_hook "symlink_variables_common_tf_from_terraform_shared_to_root_module" {
    commands = ["terragrunt-read-config"]
    execute = [
      "bash",
      "-c",
      "ln -sf '${local.relpath_to_repo_root_from_root_module}/infra/terraform/shared/variables_common.tf' '${local.root_module}/variables_common.tf' >/dev/null 2>&1"
    ]
  }

  # infra/terraform/shared配下のvariables_common.tfをinfra moduleにシンボリックリンクで配置する
  # e.g. infra/terraform/shared/variables_common.tf -> infra/terraform/aws/modules/app/variables_common.tf
  after_hook "symlink_variables_common_tf_from_terraform_shared_to_infra_module" {
    commands = ["terragrunt-read-config"]
    execute = [
      "bash",
      "-c",
      "ln -sf '${local.relpath_to_repo_root_from_infra_module}/infra/terraform/shared/variables_common.tf' '${local.relpath_to_infra_module_from_root_module}/variables_common.tf' >/dev/null 2>&1"
    ]
  }

  # [variables_<provider>.tf]
  # infra/terraform/<provider>/shared配下のvariables_<provider>.tfをroot moduleにシンボリックリンクで配置する
  # e.g. infra/terraform/aws/shared/variables_aws.tf -> infra/terraform/aws/environments/dev/init/variables_aws.tf
  after_hook "symlink_variables_provider_tf_from_provider_shared_to_root_module" {
    commands = ["terragrunt-read-config"]
    execute = [
      "bash",
      "-c",
      "ln -sf '${local.relpath_to_repo_root_from_root_module}/infra/terraform/${local.tf_provider}/shared/variables_${local.tf_provider}.tf' '${local.root_module}/variables_${local.tf_provider}.tf' >/dev/null 2>&1"
    ]
  }

  # infra/terraform/<provider>/shared配下のvariables_<provider>.tfをinfra moduleにシンボリックリンクで配置する
  # e.g. infra/terraform/aws/shared/variables_aws.tf -> infra/terraform/aws/modules/app/variables_aws.tf
  after_hook "symlink_variables_provider_tf_from_provider_shared_to_infra_module" {
    commands = ["terragrunt-read-config"]
    execute = [
      "bash",
      "-c",
      "ln -sf '${local.relpath_to_repo_root_from_infra_module}/infra/terraform/${local.tf_provider}/shared/variables_${local.tf_provider}.tf' '${local.relpath_to_infra_module_from_root_module}/variables_${local.tf_provider}.tf' >/dev/null 2>&1"
    ]
  }

  # [variables_<module>.tf]
  # infra/terraform/<provider>/shared配下のvariables_<module>.tfをroot moduleにシンボリックリンクで配置する(ファイルが存在する場合のみ)
  # e.g. infra/terraform/aws/shared/variables_org.tf -> infra/terraform/aws/environments/management/org/variables_org.tf
  after_hook "symlink_variables_module_tf_from_provider_shared_to_root_module" {
    commands = ["terragrunt-read-config"]
    execute = [
      "bash",
      "-c",
      "[[ -f '${local.repo_root}/infra/terraform/${local.tf_provider}/shared/variables_${local.module}.tf' ]] && ln -sf '${local.relpath_to_repo_root_from_root_module}/infra/terraform/${local.tf_provider}/shared/variables_${local.module}.tf' '${local.root_module}/variables_${local.module}.tf' >/dev/null 2>&1 || true"
    ]
  }

  # infra/terraform/<provider>/shared配下のvariables_<module>.tfをinfra moduleにシンボリックリンクで配置する(ファイルが存在する場合のみ)
  # e.g. infra/terraform/aws/shared/variables_org.tf -> infra/terraform/aws/modules/org/variables_org.tf
  after_hook "symlink_variables_module_tf_from_provider_shared_to_infra_module" {
    commands = ["terragrunt-read-config"]
    execute = [
      "bash",
      "-c",
      "[[ -f '${local.repo_root}/infra/terraform/${local.tf_provider}/shared/variables_${local.module}.tf' ]] && ln -sf '${local.relpath_to_repo_root_from_infra_module}/infra/terraform/${local.tf_provider}/shared/variables_${local.module}.tf' '${local.relpath_to_infra_module_from_root_module}/variables_${local.module}.tf' >/dev/null 2>&1 || true"
    ]
  }

  # [locals_common.tf]
  # infra/terraform/shared配下のlocals_common.tfをroot moduleにシンボリックリンクで配置する
  # e.g. infra/terraform/shared/locals_common.tf -> infra/terraform/aws/environments/dev/init/locals_common.tf
  after_hook "symlink_variables_common_tf_from_terraform_shared_to_root_module" {
    commands = ["terragrunt-read-config"]
    execute = [
      "bash",
      "-c",
      "ln -sf '${local.relpath_to_repo_root_from_root_module}/infra/terraform/shared/locals_common.tf' '${local.root_module}/locals_common.tf' >/dev/null 2>&1"
    ]
  }

  # infra/terraform/shared配下のlocals_common.tfをinfra moduleにシンボリックリンクで配置する
  # e.g. infra/terraform/shared/locals_common.tf -> infra/terraform/aws/modules/app/locals_common.tf
  after_hook "symlink_variables_common_tf_from_terraform_shared_to_infra_module" {
    commands = ["terragrunt-read-config"]
    execute = [
      "bash",
      "-c",
      "ln -sf '${local.relpath_to_repo_root_from_infra_module}/infra/terraform/shared/locals_common.tf' '${local.relpath_to_infra_module_from_root_module}/locals_common.tf' >/dev/null 2>&1"
    ]
  }

  # [data_common.tf]
  # infra/terraform/shared配下のdata_common.tfをroot moduleにシンボリックリンクで配置する
  # e.g. infra/terraform/shared/data_common.tf -> infra/terraform/aws/environments/dev/init/data_common.tf
  after_hook "symlink_data_common_tf_from_terraform_shared_to_root_module" {
    commands = ["terragrunt-read-config"]
    execute = [
      "bash",
      "-c",
      "ln -sf '${local.relpath_to_repo_root_from_root_module}/infra/terraform/shared/data_common.tf' '${local.root_module}/data_common.tf' >/dev/null 2>&1"
    ]
  }

  # infra/terraform/shared配下のdata_common.tfをinfra moduleにシンボリックリンクで配置する
  # e.g. infra/terraform/shared/data_common.tf -> infra/terraform/aws/modules/app/data_common.tf
  after_hook "symlink_data_common_tf_from_terraform_shared_to_infra_module" {
    commands = ["terragrunt-read-config"]
    execute = [
      "bash",
      "-c",
      "ln -sf '${local.relpath_to_repo_root_from_infra_module}/infra/terraform/shared/data_common.tf' '${local.relpath_to_infra_module_from_root_module}/data_common.tf' >/dev/null 2>&1"
    ]
  }

  # [provider.tf]
  # infra/terraform/aws/shared/provider.tfをroot moduleにシンボリックリンクで配置する
  # e.g. infra/terraform/aws/shared/provider.tf -> infra/terraform/aws/environments/dev/init/provider.tf
  after_hook "symlink_provider_tf_from_provider_shared_to_root_module" {
    commands = ["terragrunt-read-config"]
    execute = [
      "bash",
      "-c",
      "ln -sf '${local.relpath_to_repo_root_from_root_module}/infra/terraform/${local.tf_provider}/shared/provider.tf' '${local.root_module}/provider.tf' >/dev/null 2>&1"
    ]
  }

  # infra/terraform/aws/shared/provider.tfをinfra moduleにシンボリックリンクで配置する
  # e.g. infra/terraform/aws/shared/provider.tf -> infra/terraform/aws/modules/app/provider.tf
  after_hook "symlink_provider_tf_from_provider_shared_to_infra_module" {
    commands = ["terragrunt-read-config"]
    execute = [
      "bash",
      "-c",
      "ln -sf '${local.relpath_to_repo_root_from_infra_module}/infra/terraform/${local.tf_provider}/shared/provider.tf' '${local.relpath_to_infra_module_from_root_module}/provider.tf' >/dev/null 2>&1"
    ]
  }

  # [resource module symlinks]
  # Resource modules (孫モジュール) are handled by an external script because
  # they live at variable depths under modules/resource/ and need recursive
  # discovery. The script applies the same symlink strategy as the hooks above.
  # infra/terraform/shared配下およびinfra/terraform/<provider>/shared配下の共通ファイルをresource moduleに再帰的にシンボリックリンクで配置する
  # e.g. infra/terraform/shared/variables_common.tf -> infra/terraform/aws/modules/resource/kms/variables_common.tf
  # e.g. infra/terraform/aws/shared/variables_aws.tf -> infra/terraform/aws/modules/resource/kms/variables_aws.tf
  after_hook "symlink_shared_tf_files_to_resource_modules" {
    commands = ["terragrunt-read-config"]
    execute = [
      "bash",
      "-c",
      "'${local.repo_root}/scripts/bash/terraform/symlink_shared_tf_files_to_resource_modules.sh' '${local.tf_provider}' '${local.repo_root}' >/dev/null 2>&1"
    ]
  }

  # --- Terraform CLI defaults ---
  # These apply to every terraform command run through Terragrunt, enforcing
  # safe defaults so individual modules don't need to remember them.

  extra_arguments "retry_lock" {
    commands = get_terraform_commands_that_need_locking()
    arguments = [
      "-lock=true",
      "-lock-timeout=5m"
    ]
  }

  extra_arguments "disable_input" {
    commands  = get_terraform_commands_that_need_input()
    arguments = ["-input=false"]
  }

  # Ensure *.auto.tfvars files (used by terraform test) are copied into the
  # working directory when Terragrunt copies source files.
  include_in_copy = ["*.auto.tfvars"]
}
