include "root" {
  path   = "${get_repo_root()}/infra/terraform/shared/root.hcl"
  expose = true
}

locals {
  # ルートディレクトリのsecrets.users.sops.ymlからユーザー情報を読み込む(SOPS暗号化)
  users_config = jsondecode(run_cmd(
    "--terragrunt-quiet",
    "bash",
    "-c",
    "'${get_repo_root()}/scripts/bash/terraform/parse_sops_yaml_to_json.sh' '${get_repo_root()}/secrets.users.sops.yml'"
  ))
  # managementアカウントのorg moduleが出力したaccounts.ymlからアカウントIDを読み込む
  accounts_config = yamldecode(file("${get_repo_root()}/accounts.yml"))
}

inputs = {
  # ユーザー情報はsecrets.users.sops.ymlから読み込む(名前、メールアドレス、所属グループのみ)
  sso_users = try(local.users_config.users, [])
  # accounts.ymlから読み込んだアカウントIDマップを渡す (各アカウントオブジェクトからidを抽出)
  org_account_ids = { for k, v in local.accounts_config.aws.accounts : k => v.id }
}

terraform {
  source = "${get_repo_root()}//infra/terraform/${include.root.locals.tf_provider}/environments/${include.root.locals.env}/${include.root.locals.module}"

  # apply完了後にSSO start URLを.env.sampleに書き込む
  after_hook "update_env_sample_sso_url" {
    commands     = ["apply"]
    execute      = ["bash", "-c", "'${get_repo_root()}/scripts/bash/terraform/update_env_sample_sso_url.sh' '${get_repo_root()}/.env.sample' >/dev/null 2>&1"]
    run_on_error = false
  }
}
