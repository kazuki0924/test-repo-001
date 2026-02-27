include "root" {
  path   = "${get_repo_root()}/infra/terraform/shared/root.hcl"
  expose = true
}

locals {
  # 既存のOrganizationをimportするかどうかを決めるフラグ
  gh_terraform_org_import = get_env("GH_TERRAFORM_ORG_IMPORT", "true")

  # --- .env.org.github-actions-variables の読み込みとパース ---
  # repositoryルートの .env.org.github-actions-variables からOrganizationレベルのGitHub Actions変数を読み込む
  # bashスクリプトでパースしてJSON出力→jsondecodeでHCL mapに変換する
  # refs: scripts/bash/terraform/parse_env_to_json.sh
  org_variables_from_env = jsondecode(run_cmd(
    "--terragrunt-quiet",
    "bash",
    "-c",
    "'${get_repo_root()}/scripts/bash/terraform/parse_env_to_json.sh' '${get_repo_root()}/.env.org.github-actions-variables'"
  ))

  # --- secrets.org.github-actions.sops.enc.yml の読み込みとパース ---
  # repositoryルートの secrets.org.github-actions.sops.enc.yml からOrganizationレベルのGitHub Actionsシークレットを読み込む
  # SOPSで暗号化されたYAMLファイルを復号してJSON出力→jsondecodeでHCL mapに変換する
  # refs: scripts/bash/terraform/parse_sops_yaml_to_json.sh
  org_secrets_from_sops = jsondecode(run_cmd(
    "--terragrunt-quiet",
    "bash",
    "-c",
    "'${get_repo_root()}/scripts/bash/terraform/parse_sops_yaml_to_json.sh' '${get_repo_root()}/secrets.org.github-actions.sops.enc.yml'"
  ))
}

inputs = {
  secrets = {
    github = {
      token = get_env("CI", "false") == "true" ? get_env("GITHUB_TOKEN") : run_cmd("--terragrunt-quiet", "gh", "auth", "token")
    }
  }

  is_org_import = local.gh_terraform_org_import

  # .env.org.github-actions-variables から読み込んだ値をOrganization変数として設定
  org_github_actions = {
    variables = { for k, v in local.org_variables_from_env : k => { value = v, visibility = "private" } }
    secrets   = { for k, v in local.org_secrets_from_sops : k => { visibility = "private" } }
  }
  # secrets.org.github-actions.sops.enc.yml から読み込んだ値をOrganizationシークレットとして設定
  org_github_actions_secrets = local.org_secrets_from_sops
}

# [import.tf]
# terragrunt実行時にroot moduleにimport.tfを配置
# e.g. infra/terraform/github/shared/templatefile/org/import.tf.tftpl -> infra/terraform/github/environments/platform/org/import.tf
generate "import_tf_from_provider_shared_to_infra_module" {
  path      = "${include.root.locals.root_module}/import.tf"
  if_exists = "overwrite_terragrunt"
  contents = templatefile("${get_repo_root()}/infra/terraform/${include.root.locals.tf_provider}/shared/templatefile/${include.root.locals.module}/import.tf.tftpl", {
    gh_terraform_org_import = local.gh_terraform_org_import
  })
}

terraform {
  source = "${get_repo_root()}//infra/terraform/${include.root.locals.tf_provider}/environments/${include.root.locals.env}/${include.root.locals.module}"
}
