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

subdomain = {
  # (Required) The parent domain name managed by the dns_root module in the management account.
  # managementアカウントのdns_root moduleで管理される親ドメイン名。
  parent_domain_name = "my-idp-2026.click"

  # (Optional) The subdomain prefix to create (e.g., "dev" for dev.my-idp-2026.click).
  # 作成するサブドメインのプレフィックス。
  # 未指定の場合、terragruntのlocal.env(ディレクトリパスから自動導出される環境名)が使用される。
  # subdomain_prefix = "dev"
}
