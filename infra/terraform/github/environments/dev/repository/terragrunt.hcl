include "root" {
  path   = "${get_repo_root()}/infra/terraform/shared/root.hcl"
  expose = true
}

locals {
  # GitHub上にリポジトリが存在するかをgh CLIで確認する
  # gh repo viewが成功すれば存在(true)、失敗すれば不存在(false)と判定する
  # ターゲットのorg/repoを使用して、providerが実際に参照する先と一致させる
  gh_repo_exists = run_cmd(
    "--terragrunt-quiet",
    "bash",
    "-c",
    "gh repo view '${include.root.locals.org}/${include.root.locals.repo}' --json name >/dev/null 2>&1 && echo true || echo false"
  )

  # リポジトリがorganization配下かpersonal(user)配下かを判定する
  # gh repo viewでowner.typeが"Organization"ならtrue、"User"ならfalse
  is_organization_repo = local.gh_repo_exists == "true" ? run_cmd(
    "--terragrunt-quiet",
    "bash",
    "-c",
    "test \"$(gh repo view '${include.root.locals.org}/${include.root.locals.repo}' --json owner --jq '.owner.type')\" = 'Organization' && echo true || echo false"
  ) : "false"

  # 既存のrepositoryをimportするかどうかを決めるフラグ
  # リポジトリがGitHub上に存在する場合のみ、環境変数を参照してimportするかを決定する
  # リポジトリが存在しない場合はimportしない(新規作成される)
  gh_terraform_repository_import_self = local.gh_repo_exists == "true" ? get_env("GH_TERRAFORM_REPOSITORY_IMPORT_SELF", "true") : "false"

  # 既存のrepositoryのdescriptionをimportするかどうかを決めるフラグ
  gh_terraform_repository_use_existing_description = get_env("GH_TERRAFORM_REPOSITORY_IMPORT_EXISTING_DESCRIPTION", "false")

  gh_terraform_repository_existing_description = local.gh_repo_exists == "true" && local.gh_terraform_repository_use_existing_description == "true" ? run_cmd(
    "--terragrunt-quiet",
    "bash",
    "-c",
    "gh repo view '${include.root.locals.org}/${include.root.locals.repo}' --json description --jq '.description' 2>/dev/null || echo ''"
  ) : null

  # --- .env.github-actions-variables の読み込みとパース ---
  # repositoryルートの .env.github-actions-variables からGitHub Actions変数を読み込む
  # bashスクリプトでパースしてJSON出力→jsondecodeでHCL mapに変換する
  # refs: scripts/bash/terraform/parse_env_to_json.sh
  github_variables_from_env = jsondecode(run_cmd(
    "--terragrunt-quiet",
    "bash",
    "-c",
    "'${get_repo_root()}/scripts/bash/terraform/parse_env_to_json.sh' '${get_repo_root()}/.env.github-actions-variables'"
  ))

  # --- secrets.github-actions.sops.yml の読み込みとパース ---
  # repositoryルートの secrets.github-actions.sops.yml からGitHub Actionsシークレットを読み込む
  # SOPSで暗号化されたYAMLファイルを復号してJSON出力→jsondecodeでHCL mapに変換する
  # refs: scripts/bash/terraform/parse_sops_yaml_to_json.sh
  github_secrets_from_sops = jsondecode(run_cmd(
    "--terragrunt-quiet",
    "bash",
    "-c",
    "'${get_repo_root()}/scripts/bash/terraform/parse_sops_yaml_to_json.sh' '${get_repo_root()}/secrets.github-actions.sops.enc.yml'"
  ))
}

inputs = {
  secrets = {
    github = {
      token = get_env("CI", "false") == "true" ? get_env("GITHUB_TOKEN") : run_cmd("--terragrunt-quiet", "gh", "auth", "token")
    }
  }

  imported_description      = local.gh_terraform_repository_existing_description
  is_repository_import_self = local.gh_terraform_repository_import_self
  is_organization_repo      = local.is_organization_repo

  autolinks = [
    {
      key_prefix          = "REPO-"
      target_url_template = "https://github.com/${include.root.locals.org}/${include.root.locals.repo}/blob/${include.root.locals.main_branch}/<num>"
      is_alphanumeric     = true
    }
  ]

  # .env.github-actions-variables から読み込んだ値をrepository変数として設定
  github_actions = {
    variables = {
      repository = local.github_variables_from_env
    }
    secrets_keys = {
      repository = keys(local.github_secrets_from_sops)
    }
  }
  # secrets.github-actions.sops.yml から読み込んだ値をrepositoryシークレットとして設定
  github_actions_secrets = {
    repository = local.github_secrets_from_sops
  }
}

# [import.tf]
# terragrunt実行時にroot moduleにimport.tfを配置
# e.g. infra/terraform/github/shared/templatefile/repository/import.tf.tftpl -> infra/terraform/github/environments/dev/repository/import.tf
generate "import_tf_from_provider_shared_to_infra_module" {
  path      = "${include.root.locals.root_module}/import.tf"
  if_exists = "overwrite_terragrunt"
  contents = templatefile("${get_repo_root()}/infra/terraform/${include.root.locals.tf_provider}/shared/templatefile/${include.root.locals.module}/import.tf.tftpl", {
    gh_terraform_repository_import_self = local.gh_terraform_repository_import_self
    gh_repo_exists                      = local.gh_repo_exists
  })
}

terraform {
  source = "${get_repo_root()}//infra/terraform/${include.root.locals.tf_provider}/environments/${include.root.locals.env}/${include.root.locals.module}"
}
