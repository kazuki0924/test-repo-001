# 各環境で共通となるtfvars
# このファイルはinfra/terraform/aws/shared/に配置され、各root moduleにシンボリックリンクされている
# 変更はシンボリックリンク先の全root moduleに自動的に反映される
# 主にプロジェクト固有となる値を記述する
# 環境毎に異なる値は、各root moduleの環境固有.auto.tfvarsで上書きする
# 以下の理由により、上書きされる側となるデフォルトの.auto.tfvarsファイル名は先頭に"."を付与し、上書きする側のファイル名には"."を付与しない
# terraformは*.auto.tfvarsをファイル名のlexical orderで読み込むため、"."で始まるファイルはlexical orderで最初の方に読み込まれる
# e.g.
# - local.hoge.auto.tfvarsを作成し、ローカル実行時に.hoge.auto.tfvarsの値を上書きする
# - .dev.hoge.auto.tfvarsを作成し、dev環境用に値を上書きする
# https://developer.hashicorp.com/terraform/language/values/variables#variable-definition-precedence

dns = {
  # (Required) The primary domain name for the hosted zone.
  # platformアカウントで一元管理するドメイン名。
  # Route 53でドメインを購入した場合、既存のホストゾーンは自動的にimportされる。
  domain_name = "my-idp-2026.click"

  # (Optional) Subdomain delegations to child accounts.
  # 子アカウントへのサブドメイン委任設定。name_serversはaccounts.ymlから自動解決される
  # (dns_delegated module apply時にafter_hookで書き出される)。
  # subdomain_delegations = [
  #   {
  #     name_short = "dev"
  #     # name_servers is auto-resolved from accounts.yml.
  #     # To override, specify manually:
  #     # name_servers = ["ns-xxx.awsdns-xx.org", ...]
  #   }
  # ]

  # (Optional) DNS records to create directly in the parent hosted zone.
  # 親ホストゾーンに直接作成するDNSレコード。prod環境で親ドメインをそのまま使う場合に利用する。
  # records = [
  #   {
  #     # Apex domain (example.com) → CloudFront distribution (prod)
  #     name_short = "apex"
  #     name       = ""
  #     type       = "A"
  #     alias = {
  #       name    = "dxxxxxxxxxxxxx.cloudfront.net"
  #       zone_id = "Z2FDTNDATAQYW2" # CloudFront's fixed hosted zone ID
  #     }
  #   },
  #   {
  #     # www.example.com → CloudFront distribution (prod)
  #     name_short = "www"
  #     name       = "www"
  #     type       = "A"
  #     alias = {
  #       name    = "dxxxxxxxxxxxxx.cloudfront.net"
  #       zone_id = "Z2FDTNDATAQYW2"
  #     }
  #   },
  # ]
}
