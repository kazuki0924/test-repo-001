# management環境固有のdns_root設定
# .dns_root.auto.tfvars(シンボリックリンク)のデフォルト値を上書きする

dns = {
  domain_name = "my-idp-2026.click"

  subdomain_delegations = [
    {
      name_short = "dev"
    }
  ]
}
