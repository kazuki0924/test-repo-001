# This terragrunt.hcl file is the only file needed to initialize the root module. When adding new root modules, simply copy this file to the new module's directory and run `terragrunt init` to set up the necessary imports and configurations.

# NOTE: for init module, run `terragrunt init --backend-bootstrap` to create the S3 bucket for tfstate if it does not exist. If the bucket already exists, it will be imported.

include "root" {
  # 共通terragrunt.hcl(root.hcl)を継承
  path   = "${get_repo_root()}/infra/terraform/shared/root.hcl"
  expose = true
}

locals {
  # terragruntがS3 bucketを自動生成した場合はimportし、そうでない場合は作成する
  # S3 bucketが既に存在するかをチェック
  s3_bucket_tfstate_exists = run_cmd(
    "--terragrunt-quiet",
    "bash",
    "-c",
    "[[ -n $(aws s3api head-bucket --bucket '${include.root.locals.tfstate_backend_s3_name}' 2>/dev/null && echo exists) ]] && echo true || echo false"
  )
  # GitHub OIDC providerが既に存在するかをチェック
  github_oidc_provider_exists = run_cmd(
    "--terragrunt-quiet",
    "bash",
    "-c",
    "[[ -n $(aws iam list-open-id-connect-providers --query 'OpenIDConnectProviderList[?ends_with(Arn, `oidc-provider/${include.root.locals.github.oidc.provider}`)]' --output text 2>/dev/null) ]] && echo true || echo false"
  )
  # GitHub OIDC providerのARNを取得
  iam_openid_connect_provider_github_id = run_cmd(
    "--terragrunt-quiet",
    "bash",
    "-c",
    "aws iam list-open-id-connect-providers --query 'OpenIDConnectProviderList[?ends_with(Arn, `oidc-provider/${include.root.locals.github.oidc.provider}`)].Arn | [0]' --output text 2>/dev/null | grep -v '^None$' || true"
  )
}

# [import.tf]
# terragrunt実行時にroot moduleにimport.tfを配置
# e.g. infra/terraform/<provider>/shared/templatefile/<module>/import.tf.tftpl -> infra/terraform/<provider>/environments/<env>/<module>/import.tf
generate "import_tf_from_provider_shared_to_infra_module" {
  path      = "${include.root.locals.root_module}/import.tf"
  if_exists = "overwrite_terragrunt"
  contents = templatefile("${get_repo_root()}/infra/terraform/${include.root.locals.tf_provider}/shared/templatefile/${include.root.locals.module}/import.tf.tftpl", {
    tfstate_backend_s3_name               = include.root.locals.tfstate_backend_s3_name
    s3_bucket_tfstate_exists              = local.s3_bucket_tfstate_exists
    github_oidc_provider_exists           = local.github_oidc_provider_exists
    iam_openid_connect_provider_github_id = local.iam_openid_connect_provider_github_id
  })
}
