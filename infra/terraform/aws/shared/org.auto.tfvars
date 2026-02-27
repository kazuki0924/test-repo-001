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

organizational_units = {
  units = [
    {
      name_short                       = "platform"
      use_name_short_for_resource_name = true
    },
    {
      name_short                       = "project-a"
      use_name_short_for_resource_name = true
    }
  ]
}

iam_admin_user = {
  use_name_short_for_resource_name = true
  account_alias                    = "my-org-0123456789"
}

delegated_administrators = {
  administrators = [
    {
      account_name_short = "platform"
      service_principal  = "sso.amazonaws.com"
    }
  ]
}

account = {
  accounts = [
    {
      name_short                       = "platform"
      use_name_short_for_resource_name = true
      email                            = "techreed2023+platform@gmail.com"
      ou_name_short                    = "platform"
    },
    {
      name_short                       = "project-a-dev"
      use_name_short_for_resource_name = true
      email                            = "techreed2023+project-a-dev@gmail.com"
      ou_name_short                    = "project-a"
    },
    # {
    #   name_short                       = "project-a-stg"
    #   use_name_short_for_resource_name = true
    #   email                            = "techreed2023+project-a-stg@gmail.com"
    #   ou_name_short                    = "project-a"
    # },
    # {
    #   name_short                       = "project-a-prod"
    #   use_name_short_for_resource_name = true
    #   email                            = "techreed2023+project-a-prod@gmail.com"
    #   ou_name_short                    = "project-a"
    # }
  ]
}
