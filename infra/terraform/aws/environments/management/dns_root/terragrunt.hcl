include "root" {
  path   = "${get_repo_root()}/infra/terraform/shared/root.hcl"
  expose = true
}

locals {
  # .auto.tfvarsからドメイン名を読み込む(Route 53ホストゾーンのimport判定に使用)
  dns_domain_name = run_cmd(
    "--terragrunt-quiet",
    "bash",
    "-c",
    "grep -oP 'domain_name\\s*=\\s*\"\\K[^\"]+' '${get_original_terragrunt_dir()}/.auto.tfvars' 2>/dev/null || echo ''"
  )

  # Route 53にホストゾーンが既に存在するかチェック
  # Route 53でドメインを購入した場合、ホストゾーンが自動作成されるためimportが必要
  hosted_zone_exists = run_cmd(
    "--terragrunt-quiet",
    "bash",
    "-c",
    "[[ -n '${local.dns_domain_name}' ]] && [[ -n $(aws route53 list-hosted-zones-by-name --dns-name '${local.dns_domain_name}' --max-items 1 --query \"HostedZones[?Name=='${local.dns_domain_name}.'].Id | [0]\" --output text 2>/dev/null | grep -v '^None$') ]] && echo true || echo false"
  )

  # ホストゾーンIDを取得(import用)
  hosted_zone_id = run_cmd(
    "--terragrunt-quiet",
    "bash",
    "-c",
    "[[ -n '${local.dns_domain_name}' ]] && aws route53 list-hosted-zones-by-name --dns-name '${local.dns_domain_name}' --max-items 1 --query \"HostedZones[?Name=='${local.dns_domain_name}.'].Id | [0]\" --output text 2>/dev/null | sed 's|/hostedzone/||' | grep -v '^None$' || true"
  )

  # accounts.ymlからDNS NS recordsを読み込む
  # dns_delegated moduleのafter_hookで書き出されたNSレコードを自動取得する
  # 新構造: aws.dns.{project}.{env}.name_servers(プロジェクト単位でネスト)
  accounts_config       = yamldecode(file("${get_repo_root()}/accounts.yml"))
  dns_ns_records_nested = try(local.accounts_config.aws.dns, {})
}

inputs = {
  # accounts.ymlから読み込んだNSレコードマップを渡す (subdomain_prefix => name_servers)
  # subdomain_delegationsのname_serversを自動解決する際に使用する
  # プロジェクト単位のネスト構造をフラット化して渡す
  dns_ns_records = merge([
    for project, envs in local.dns_ns_records_nested : {
      for env, config in envs : env => config.name_servers
    }
  ]...)
}

# [import.tf]
# terragrunt実行時にroot moduleにimport.tfを配置
# Route 53でドメインを購入した場合、既存のホストゾーンをimportする
generate "import_tf_from_provider_shared_to_infra_module" {
  path      = "${include.root.locals.root_module}/import.tf"
  if_exists = "overwrite_terragrunt"
  contents = templatefile("${get_repo_root()}/infra/terraform/${include.root.locals.tf_provider}/shared/templatefile/${include.root.locals.module}/import.tf.tftpl", {
    hosted_zone_exists = local.hosted_zone_exists
    hosted_zone_id     = local.hosted_zone_id
  })
}
