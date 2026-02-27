include "root" {
  path   = "${get_repo_root()}/infra/terraform/shared/root.hcl"
  expose = true
}

locals {
  # AWS Organizationが既に存在するかをチェック
  organization_exists = run_cmd(
    "--terragrunt-quiet",
    "bash",
    "-c",
    "[[ -n $(aws organizations describe-organization --query 'Organization.Id' --output text 2>/dev/null) ]] && echo true || echo false"
  )
  # AWS OrganizationのIDを取得(存在しない場合は空文字列)
  # NOTE: run_cmdはternary演算子の条件に関わらず評価時に実行されるため、bash内でエラーハンドリングする
  organization_id = run_cmd(
    "--terragrunt-quiet",
    "bash",
    "-c",
    "aws organizations describe-organization --query 'Organization.Id' --output text 2>/dev/null || echo ''"
  )
  # managementアカウントのIDを取得(accounts.ymlに書き出すため)
  management_account_id = run_cmd(
    "--terragrunt-quiet",
    "bash",
    "-c",
    "aws sts get-caller-identity --query Account --output text 2>/dev/null || echo ''"
  )
}

# [import.tf]
# terragrunt実行時にroot moduleにimport.tfを配置
# e.g. infra/terraform/<provider>/shared/templatefile/<module>/import.tf.tftpl -> infra/terraform/<provider>/environments/<env>/<module>/import.tf
generate "import_tf_from_provider_shared_to_infra_module" {
  path      = "${include.root.locals.root_module}/import.tf"
  if_exists = "overwrite_terragrunt"
  contents = templatefile("${get_repo_root()}/infra/terraform/${include.root.locals.tf_provider}/shared/templatefile/${include.root.locals.module}/import.tf.tftpl", {
    organization_exists = local.organization_exists
    organization_id     = local.organization_id
  })
}

terraform {
  source = "${get_repo_root()}//infra/terraform/${include.root.locals.tf_provider}/environments/${include.root.locals.env}/${include.root.locals.module}"

  # apply完了後にaccount_idsをproject rootのaccounts.ymlに書き出す
  # platformアカウント等、他のAWSアカウントからアカウントIDを参照する際に使用する
  after_hook "export_accounts_yml" {
    commands     = ["apply"]
    execute      = ["bash", "-c", "'${get_repo_root()}/scripts/bash/terraform/export_accounts_yml.sh' '${get_repo_root()}' '${local.management_account_id}'"]
    run_on_error = false
  }

  # apply完了後にIAM管理者ユーザーの初回ログインパスワードをsecrets.sops.ymlに書き出す
  # secrets.sops.ymlはプレーンテキストのYAMLファイルで、gitignoreされている
  after_hook "export_iam_admin_password_to_secrets_sops_yml" {
    commands     = ["apply"]
    execute      = ["bash", "-c", "'${get_repo_root()}/scripts/bash/terraform/export_iam_admin_password_to_secrets_sops_yml.sh' '${get_repo_root()}'"]
    run_on_error = false
  }
}
