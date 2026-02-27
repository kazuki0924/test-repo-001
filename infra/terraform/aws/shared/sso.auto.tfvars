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

identity_center = {
  # (Optional) Custom alias for the AWS access portal URL (IPv4-only).
  # This only affects the IPv4-only URL (*.awsapps.com/start) in the AWS console.
  # The sso_start_url output uses the dual-stack URL (*.app.aws) which is not affected by this alias.
  # Example: portal_alias = "my-company" → https://my-company.awsapps.com/start (IPv4-only)
  # AWSコンソールでエイリアスを設定後、ここに記載。IPv4専用URL(*.awsapps.com/start)にのみ適用。
  # sso_start_url出力はデュアルスタックURL(*.app.aws)を使用するため影響を受けない。
  # portal_alias = "my-company"

  groups = [
    {
      name_short   = "sre"
      display_name = "SRE"
      description  = "SRE group with admin access to all accounts"
    },
    {
      name_short   = "project-a-admin"
      display_name = "Project A Administrators"
      description  = "Admin access to Project A accounts"
    },
    {
      name_short   = "project-a-dev"
      display_name = "Project A Developers"
      description  = "Developer access to Project A accounts"
    }
  ]
  permission_sets = [
    {
      name_short          = "admin"
      description         = "Administrator access"
      managed_policy_arns = ["arn:aws:iam::aws:policy/AdministratorAccess"]
    },
    {
      name_short          = "dev"
      description         = "Developer access"
      managed_policy_arns = ["arn:aws:iam::aws:policy/PowerUserAccess"]
    }
  ]
  account_assignments = [
    # sre: admin for all accounts
    {
      permission_set_name_short = "admin"
      principal_name_short      = "sre"
      target_account_name_short = "platform"
    },
    {
      permission_set_name_short = "admin"
      principal_name_short      = "sre"
      target_account_name_short = "project-a-dev"
    },
    # project-a-admin: admin for project-a-* accounts
    {
      permission_set_name_short = "admin"
      principal_name_short      = "project-a-admin"
      target_account_name_short = "project-a-dev"
    },
    # project-a-dev: dev for project-a-* accounts
    {
      permission_set_name_short = "dev"
      principal_name_short      = "project-a-dev"
      target_account_name_short = "project-a-dev"
    }
  ]
}
