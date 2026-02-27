# Module-specific variable definitions for the "sso" module
# ssoモジュール固有のvariable定義
#
# This file is automatically symlinked to the sso infra module and its root module
# when running terragrunt commands (e.g., `terragrunt run plan --all`).
# Changes to this file are reflected in the sso module only. Do not manually copy — symlinks
# are created by terragrunt hooks in root.hcl.
#
# Note: This file is NOT symlinked to resource modules (modules/resource/*/).
# Variables needed by resource modules must be defined in variables_aws.tf instead.
#
# 当ファイルはterragruntコマンド実行時(e.g. `terragrunt run plan --all`)にssoのinfra moduleと
# root moduleにsymbolic linkが自動作成されるため、手動でコピーして用意する必要はありません。
# オリジナルのファイルの変更がsso moduleに自動的に反映されます。
#
# 注意: 当ファイルはresource module(modules/resource/*/)にはsymlinkされません。
# resource moduleで使用する変数はvariables_aws.tfに定義してください。

variable "sso_users" {
  description = "AWS IAM Identity Center (SSO) ユーザー一覧(secrets.users.sops.ymlから読み込み)"
  sensitive   = false
  nullable    = false

  type = list(object({
    # (Optional) ユーザーの氏名(例: "John Smith")
    # display_nameとして使用され、given_name/family_nameは自動的に分割される
    name = optional(string, "John Smith")
    # (Optional) メールアドレス(Identity Centerのuser_nameとしても使用)
    # name_shortはメールアドレスの@より前の部分から自動生成される
    email = optional(string, "john-smith@example.com")
    # (Optional) 所属するグループのname_shortリスト
    groups = optional(list(string), ["sre"])
  }))

  default = [
    {
      name   = "John Smith"
      email  = "john-smith@example.com"
      groups = ["sre"]
    }
  ]
}

variable "identity_center" {
  description = "AWS IAM Identity Center (SSO)"
  sensitive   = false
  nullable    = false

  type = object({
    # (Optional) Custom alias for the AWS access portal URL (IPv4-only).
    # This only affects the IPv4-only URL (*.awsapps.com/start) in the AWS console.
    # The sso_start_url output uses the dual-stack URL (*.app.aws) which is not affected by this alias.
    # Example: setting portal_alias = "my-company" produces https://my-company.awsapps.com/start (IPv4-only)
    # Note: The alias must first be configured manually in the AWS IAM Identity Center console
    #       (Dashboard > Settings > Customize). This is a one-time, irreversible operation in AWS.
    # AWSアクセスポータルURL(IPv4専用)のカスタムエイリアス。
    # sso_start_url出力はデュアルスタックURL(*.app.aws)を使用するため、このエイリアスの影響を受けない。
    # 例: portal_alias = "my-company" → https://my-company.awsapps.com/start(IPv4専用)
    # 注意: エイリアスはAWS IAM Identity Centerコンソールで事前に手動設定する必要がある
    #       (Dashboard > Settings > Customize)。AWSでの一度限りの不可逆操作。
    # NOTE: null means "do not set a portal alias". This is an irreversible operation in AWS.
    # NOTE: nullは「ポータルエイリアスを設定しない」を意味する。AWSでの不可逆操作のため。
    portal_alias = optional(string, null)

    groups = optional(list(object({
      # (Optional) グループを一意に識別する短縮名
      name_short = optional(string, "admin")
      # (Optional) グループの表示名
      display_name = optional(string, "Administrators")
      # (Optional) グループの説明
      description = optional(string, "")
      })), [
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
    ])

    permission_sets = optional(list(object({
      resource_prefix = optional(string, "sso-ps-")
      name_short      = optional(string, "admin")
      # (Optional) When true, use name_short directly as the AWS resource name instead of the full naming convention (prefix + resource_prefix + name_short + suffix).
      # Useful for resources with naming constraints (e.g., SSO Permission Set name max 32 characters).
      # trueの場合、フルネーミング規則の代わりにname_shortをそのままAWSリソース名として使用する。
      # SSO Permission Set名の最大32文字制限等、リソース名に文字数制限がある場合に有効。
      use_name_short_for_resource_name = optional(bool, true)
      description                      = optional(string, "")
      # (Optional) The length of time that the application user sessions are valid in the ISO-8601 standard. Default: PT1H.
      session_duration = optional(string, "PT1H")
      # (Optional) The relay state URL used to redirect users within the application during the federation authentication process.
      # NOTE: null means "no relay state redirect". An empty string would be an invalid URL.
      # NOTE: nullは「リレーステートによるリダイレクトなし」を意味する。空文字列は無効なURLとなる。
      relay_state = optional(string, null)
      # (Optional) AWS管理ポリシーのARNリスト
      managed_policy_arns = optional(list(string), ["arn:aws:iam::aws:policy/AdministratorAccess"])
      # (Optional) カスタマー管理ポリシーのリスト(AWSアカウント内で作成したIAMポリシー)
      customer_managed_policies = optional(list(object({
        # (Optional) カスタマー管理ポリシーの名前
        name = optional(string, "CustomPolicy")
        # (Optional) カスタマー管理ポリシーのパス
        path = optional(string, "/")
      })), [])
      # (Optional) インラインポリシー(JSON文字列)。Permission Setに直接埋め込むポリシー
      # NOTE: null means "no inline policy". An empty string would be an invalid JSON policy.
      # NOTE: nullは「インラインポリシーなし」を意味する。空文字列は無効なJSONポリシーとなる。
      inline_policy = optional(string, null)
      # (Optional) アクセス許可境界。Permission Setの最大権限を制限する
      permissions_boundary = optional(object({
        # (Optional) AWS管理ポリシーのARN(customer_managed_policyと排他)
        # NOTE: null because mutually exclusive with customer_managed_policy. Set one or the other, not both.
        # NOTE: customer_managed_policyと排他のためnull。どちらか一方のみを設定する。
        managed_policy_arn = optional(string, null)
        # (Optional) カスタマー管理ポリシー(managed_policy_arnと排他)
        # NOTE: null because mutually exclusive with managed_policy_arn. Set one or the other, not both.
        # NOTE: managed_policy_arnと排他のためnull。どちらか一方のみを設定する。
        customer_managed_policy = optional(object({
          # (Optional) カスタマー管理ポリシーの名前
          name = optional(string, "BoundaryPolicy")
          # (Optional) カスタマー管理ポリシーのパス
          path = optional(string, "/")
        }), null)
        # NOTE: null means "no permissions boundary configured". Most permission sets don't need one.
        # NOTE: nullは「アクセス許可境界を設定しない」を意味する。多くのPermission Setでは不要。
      }), null)
      })), [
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
    ])

    account_assignments = optional(list(object({
      # Permission Setのname_short
      permission_set_name_short = optional(string, "admin")
      # (Optional) The entity type for which the assignment will be created. Valid values: USER, GROUP.
      principal_type = optional(string, "GROUP")
      # (Optional) 割り当て対象のname_short(groupsで定義したname_short、またはsso_usersのemailから生成されたname_short)
      # principal_typeがGROUPの場合はgroupsのname_short、USERの場合はsso_usersのemailの@より前の部分を指定
      principal_name_short = optional(string, "admin")
      # 対象アカウントのname_short(org moduleで定義したname_short)
      # org_account_idsから自動的にAWSアカウントIDに解決される
      # NOTE: null because mutually exclusive with target_account_id. Set one or the other.
      # NOTE: target_account_idと排他のためnull。いずれか一方を指定する。
      target_account_name_short = optional(string, null)
      # (Optional) 対象アカウントのAWSアカウントID (12桁) を直接指定する場合
      # target_account_name_shortとtarget_account_idのいずれか一方を指定すること
      # NOTE: null because mutually exclusive with target_account_name_short. Set one or the other.
      # NOTE: target_account_name_shortと排他のためnull。いずれか一方を指定する。
      target_account_id = optional(string, null)
      })), [
      {
        permission_set_name_short = "admin"
        principal_name_short      = "admin"
        target_account_id         = "123456789012"
      }
    ])
  })

  validation {
    condition = alltrue([
      for assignment in var.identity_center.account_assignments : contains([
        "USER",
        "GROUP",
      ], assignment.principal_type)
    ])
    error_message = "identity_center.account_assignments.principal_typeは次のいずれかを指定してください: USER, GROUP"
  }

  validation {
    condition = alltrue([
      for assignment in var.identity_center.account_assignments :
      (assignment.target_account_name_short != null) != (assignment.target_account_id != null)
    ])
    error_message = "identity_center.account_assignments: target_account_name_shortとtarget_account_idのいずれか一方を指定してください"
  }

  default = {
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
      {
        permission_set_name_short = "admin"
        principal_name_short      = "project-a-admin"
        target_account_name_short = "project-a-dev"
      },
      {
        permission_set_name_short = "dev"
        principal_name_short      = "project-a-dev"
        target_account_name_short = "project-a-dev"
      }
    ]
  }
}

variable "org_account_ids" {
  description = "org moduleから出力されるアカウントIDマップ (name_short => account_id)"
  sensitive   = false
  nullable    = false

  type = map(string)
  default = {
    "platform"      = "123456789012"
    "project-a-dev" = "234567890123"
  }
}
