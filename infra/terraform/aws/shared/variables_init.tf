# Module-specific variable definitions for the "init" module
# initモジュール固有のvariable定義
#
# This file is automatically symlinked to the init infra module and its root module
# when running terragrunt commands (e.g., `terragrunt run plan --all`).
# Changes to this file are reflected in the init module only. Do not manually copy — symlinks
# are created by terragrunt hooks in root.hcl.
#
# Note: This file is NOT symlinked to resource modules (modules/resource/*/).
# Variables needed by resource modules must be defined in variables_aws.tf instead.
#
# 当ファイルはterragruntコマンド実行時(e.g. `terragrunt run plan --all`)にinitのinfra moduleと
# root moduleにsymbolic linkが自動作成されるため、手動でコピーして用意する必要はありません。
# オリジナルのファイルの変更がinit moduleに自動的に反映されます。
#
# 注意: 当ファイルはresource module(modules/resource/*/)にはsymlinkされません。
# resource moduleで使用する変数はvariables_aws.tfに定義してください。

variable "github" {
  description = "AWS resources for GitHub"
  sensitive   = false
  nullable    = true

  type = object({
    oidc = optional(object({
      provider_name         = optional(string, "token.actions.githubusercontent.com")
      repository_allow_list = optional(set(string), ["*"])
      iam_role = optional(object({
        resource_prefix = optional(string, "iam-role-")
        name_short      = optional(string, "github-actions")
        # (Optional) When true, use name_short directly as the AWS resource name instead of the full naming convention.
        # Useful for resources with naming constraints (e.g., IAM role name max 64 characters).
        # trueの場合、フルネーミング規則の代わりにname_shortをそのままAWSリソース名として使用する。
        # IAMロール名の最大64文字制限等、リソース名に文字数制限がある場合に有効。
        use_name_short_for_resource_name = optional(bool, false)
        # Decision: Configurable IAM policy ARNs for GitHub Actions role.
        # Default: PowerUserAccess + IAMFullAccess (sufficient for most Terraform operations)
        # Alternative: AdministratorAccess (required for deploying organization-level resources like AWS Organizations, SSO, etc.)
        policy_arns = optional(set(string), [
          "arn:aws:iam::aws:policy/PowerUserAccess",
          "arn:aws:iam::aws:policy/IAMFullAccess",
        ])
      }), {})
    }), {}) # Corrected: Default for oidc object, null if optional and no specific default attrs
  })

  default = {
    oidc = {
      provider_name = "token.actions.githubusercontent.com"
      iam_role = {
        name_short = "github-actions"
      }
    }
  }
}
