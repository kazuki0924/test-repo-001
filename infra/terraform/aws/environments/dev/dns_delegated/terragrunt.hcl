include "root" {
  path   = "${get_repo_root()}/infra/terraform/shared/root.hcl"
  expose = true
}

terraform {
  source = "${get_repo_root()}//infra/terraform/${include.root.locals.tf_provider}/environments/${include.root.locals.env}/${include.root.locals.module}"

  # apply完了後にNSレコードをaccounts.ymlに書き出す
  # platformアカウントのdns_root moduleがsubdomain_delegationsのname_serversを自動解決する際に使用する
  # プロジェクト名と環境名を渡してネスト構造(dns.project-a.dev)で書き出す
  after_hook "export_dns_ns_to_accounts_yml" {
    commands     = ["apply"]
    execute      = ["bash", "-c", "'${get_repo_root()}/scripts/bash/terraform/export_dns_ns_to_accounts_yml.sh' '${get_repo_root()}' '${include.root.locals.system}' '${include.root.locals.env}'"]
    run_on_error = false
  }
}
