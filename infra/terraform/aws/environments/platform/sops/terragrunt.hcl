include "root" {
  # 共通terragrunt.hcl(root.hcl)を継承
  path   = "${get_repo_root()}/infra/terraform/shared/root.hcl"
  expose = true
}

locals {
  sops = {
    kms = {
      primary = {
        resource_prefix = "kms-"
        name_short      = "sops"
      }
      replica = {
        resource_prefix = "kms-replica-"
        name_short      = "sops"
      }
    }
  }
  kms_sops_alias = {
    primary = "${include.root.locals.prefix}${local.sops.kms.primary.resource_prefix}${local.sops.kms.primary.name_short}"
    replica = "${include.root.locals.prefix}${local.sops.kms.replica.resource_prefix}${local.sops.kms.replica.name_short}"
  }
  sops_kms_exists = run_cmd(
    "--terragrunt-quiet",
    "bash",
    "-c",
    "[[ -n $(aws kms list-aliases --query 'Aliases[?AliasName==`alias/${local.kms_sops_alias.primary}`]' --output text 2>/dev/null) ]] && echo true || echo false"
  )
  # SOPS KMSキーIDを取得(存在しない場合は空文字列)
  # NOTE: run_cmdはternary演算子の条件に関わらず評価時に実行されるため、bash内でエラーハンドリングする
  sops_kms_key_id = run_cmd(
    "--terragrunt-quiet",
    "bash",
    "-c",
    "aws kms describe-key --key-id alias/${local.kms_sops_alias.primary} --query KeyMetadata.KeyId --output text 2>/dev/null || echo ''"
  )
}

terraform {
  # apply完了後にSOPS KMS ARNを.env.sampleに書き込む
  after_hook "update_env_sample_sops_kms_arn" {
    commands     = ["apply"]
    execute      = ["bash", "-c", "'${get_repo_root()}/scripts/bash/terraform/update_env_sample_sops_kms_arn.sh' '${get_repo_root()}/.env.sample' 'platform' >/dev/null 2>&1"]
    run_on_error = false
  }
}

# [import.tf]
# terragrunt実行時にroot moduleにimport.tfを配置
# e.g. infra/terraform/<provider>/shared/templatefile/<module>/import.tf.tftpl -> infra/terraform/<provider>/environments/<env>/<module>/import.tf
generate "import_tf_from_provider_shared_to_infra_module" {
  path      = "${include.root.locals.root_module}/import.tf"
  if_exists = "overwrite_terragrunt"
  contents = templatefile("${get_repo_root()}/infra/terraform/${include.root.locals.tf_provider}/shared/templatefile/${include.root.locals.module}/import.tf.tftpl", {
    sops_kms_exists        = local.sops_kms_exists
    kms_sops_alias_primary = local.kms_sops_alias.primary
    kms_sops_alias_replica = local.kms_sops_alias.replica
    create_kms_replica     = get_env("CREATE_KMS_REPLICA", "false")
    sops_kms_key_id        = local.sops_kms_key_id
  })
}
