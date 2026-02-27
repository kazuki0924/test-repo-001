# Module-specific variable definitions for the "org" module
# orgモジュール固有のvariable定義
#
# This file is automatically symlinked to the org infra module and its root module
# when running terragrunt commands (e.g., `terragrunt run plan --all`).
# Changes to this file are reflected in the org module only. Do not manually copy — symlinks
# are created by terragrunt hooks in root.hcl.
#
# Note: This file is NOT symlinked to resource modules (modules/resource/*/).
# Variables needed by resource modules must be defined in variables_aws.tf instead.
#
# 当ファイルはterragruntコマンド実行時(e.g. `terragrunt run plan --all`)にorgのinfra moduleと
# root moduleにsymbolic linkが自動作成されるため、手動でコピーして用意する必要はありません。
# オリジナルのファイルの変更がorg moduleに自動的に反映されます。
#
# 注意: 当ファイルはresource module(modules/resource/*/)にはsymlinkされません。
# resource moduleで使用する変数はvariables_aws.tfに定義してください。

variable "organizations" {
  description = "AWS Organizations"
  sensitive   = false
  nullable    = false

  type = object({
    # (Optional) Specify "ALL" (default) or "CONSOLIDATED_BILLING".
    feature_set = optional(string, "ALL")
    # (Optional) List of AWS service principal names for which you want to enable integration with your organization.
    # refs:
    # - AWS services that you can use with AWS Organizations: https://docs.aws.amazon.com/organizations/latest/userguide/orgs_integrate_services_list.html
    aws_service_access_principals = optional(list(string), [
      "access-analyzer.amazonaws.com", # IAM Access Analyzer
      "account.amazonaws.com",         # AWS Account Management
      # "artifact.amazonaws.com",                               # AWS Artifact
      # "auditmanager.amazonaws.com",                           # AWS Audit Manager
      "backup.amazonaws.com",                  # AWS Backup
      "billing-cost-management.amazonaws.com", # AWS Billing and Cost Management
      "cloudtrail.amazonaws.com",              # AWS CloudTrail
      "compute-optimizer.amazonaws.com",       # AWS Compute Optimizer
      "config.amazonaws.com",                  # AWS Config
      # "controltower.amazonaws.com",                           # AWS Control Tower
      "cost-optimization-hub.bcm.amazonaws.com", # AWS Cost Optimization Hub
      "detective.amazonaws.com",                 # Amazon Detective
      "devops-guru.amazonaws.com",               # Amazon DevOps Guru
      # "ds.amazonaws.com",                                     # AWS Directory Service
      "ec2.amazonaws.com",                 # Amazon EC2 (Declarative Policies)
      "ec2.capacitymanager.amazonaws.com", # EC2 Capacity Manager
      # "dashboard.eks.amazonaws.com",                            # Amazon EKS
      "fms.amazonaws.com",       # AWS Firewall Manager (also manages Shield/WAF across organization)
      "guardduty.amazonaws.com", # Amazon GuardDuty
      # "malware-protection.guardduty.amazonaws.com", # Amazon GuardDuty Malware Protection
      "health.amazonaws.com",     # AWS Health
      "iam.amazonaws.com",        # AWS IAM
      "inspector2.amazonaws.com", # Amazon Inspector
      # "ipam.amazonaws.com",                                   # Amazon VPC IPAM
      # "license-management.marketplace.amazonaws.com",         # AWS Marketplace
      # "license-manager.amazonaws.com",                        # AWS License Manager
      # "license-manager.member-account.amazonaws.com",         # AWS License Manager (member account)
      # "license-manager-linux-subscriptions.amazonaws.com",    # AWS License Manager (Linux subscriptions)
      # "macie.amazonaws.com",                                  # Amazon Macie
      "member.org.stacksets.cloudformation.amazonaws.com", # AWS CloudFormation StackSets
      # "mgn.amazonaws.com",                                    # AWS Application Migration Service
      "networkmanager.amazonaws.com",     # AWS Network Manager
      "notifications.amazonaws.com",      # AWS User Notifications
      "observabilityadmin.amazonaws.com", # Amazon CloudWatch (Observability Admin)
      # "private-marketplace.marketplace.amazonaws.com",        # AWS Marketplace Private Marketplace
      # "procurement-insights.marketplace.amazonaws.com",       # AWS Marketplace Procurement Insights
      # "q.amazonaws.com",                                      # Amazon Q Developer
      # "ram.amazonaws.com",                                    # AWS Resource Access Manager
      # "reachabilityanalyzer.networkinsights.amazonaws.com",   # Amazon VPC Reachability Analyzer
      "reporting.trustedadvisor.amazonaws.com", # AWS Trusted Advisor
      "resource-explorer-2.amazonaws.com",      # AWS Resource Explorer
      "security-ir.amazonaws.com",              # AWS Security Incident Response
      "securityhub.amazonaws.com",              # AWS Security Hub
      # "securitylake.amazonaws.com",                           # Amazon Security Lake
      "selfservicereporting.managedservices.amazonaws.com", # AWS Managed Services
      "servicecatalog.amazonaws.com",                       # AWS Service Catalog
      "servicequotas.amazonaws.com",                        # Service Quotas
      "ssm.amazonaws.com",                                  # AWS Systems Manager
      "sso.amazonaws.com",                                  # AWS IAM Identity Center (SSO)
      # "storage-lens.s3.amazonaws.com",                        # Amazon S3 Storage Lens
      "tagpolicies.tag.amazonaws.com", # Tag Policies
      "wellarchitected.amazonaws.com", # AWS Well-Architected Tool
    ])
    # (Optional) List of Organizations policy types to enable in the Organization Root.
    # refs:
    # - EnablePolicyType API: https://docs.aws.amazon.com/organizations/latest/APIReference/API_EnablePolicyType.html
    enabled_policy_types = optional(list(string), [
      # "AISERVICES_OPT_OUT_POLICY",
      # "BACKUP_POLICY",
      # "BEDROCK_POLICY",
      # "CHATBOT_POLICY",
      # "DECLARATIVE_POLICY_EC2",
      # "INSPECTOR_POLICY",
      # "NETWORK_SECURITY_DIRECTOR_POLICY",
      # "RESOURCE_CONTROL_POLICY",
      "S3_POLICY",
      # "SECURITYHUB_POLICY",
      "SERVICE_CONTROL_POLICY",
      "TAG_POLICY",
      # "UPGRADE_ROLLOUT_POLICY",
    ])
  })

  validation {
    condition = contains([
      "ALL",
      "CONSOLIDATED_BILLING",
    ], var.organizations.feature_set)
    error_message = "organizations.feature_setは次のいずれかを指定してください: ALL, CONSOLIDATED_BILLING"
  }

  validation {
    condition = alltrue([
      for policy_type in var.organizations.enabled_policy_types : contains([
        "AISERVICES_OPT_OUT_POLICY",
        "BACKUP_POLICY",
        "BEDROCK_POLICY",
        "CHATBOT_POLICY",
        "DECLARATIVE_POLICY_EC2",
        "INSPECTOR_POLICY",
        "NETWORK_SECURITY_DIRECTOR_POLICY",
        "RESOURCE_CONTROL_POLICY",
        "S3_POLICY",
        "SECURITYHUB_POLICY",
        "SERVICE_CONTROL_POLICY",
        "TAG_POLICY",
        "UPGRADE_ROLLOUT_POLICY",
      ], policy_type)
    ])
    error_message = "organizations.enabled_policy_typesは次のいずれかを指定してください: AISERVICES_OPT_OUT_POLICY, BACKUP_POLICY, BEDROCK_POLICY, CHATBOT_POLICY, DECLARATIVE_POLICY_EC2, INSPECTOR_POLICY, NETWORK_SECURITY_DIRECTOR_POLICY, RESOURCE_CONTROL_POLICY, S3_POLICY, SECURITYHUB_POLICY, SERVICE_CONTROL_POLICY, TAG_POLICY, UPGRADE_ROLLOUT_POLICY"
  }

  default = {
    feature_set = "ALL"
  }
}

variable "organizational_units" {
  description = "AWS Organizations Organizational Units"
  sensitive   = false
  nullable    = false

  type = object({
    units = optional(list(object({
      resource_prefix = optional(string, "ou-")
      name_short      = optional(string, "product-a")
      # (Optional) When true, use name_short directly as the AWS resource name instead of the full naming convention (prefix + resource_prefix + name_short + suffix).
      # Useful for resources with naming constraints (e.g., max character limits).
      # trueの場合、フルネーミング規則の代わりにname_shortをそのままAWSリソース名として使用する。
      # リソース名に文字数制限がある場合に有効。
      use_name_short_for_resource_name = optional(bool, false)
      })), [
      # Example organizational unit configuration
      {
        # refs:
        # - [AWS]Organizationsにおけるマルチアカウント構成のベストプラクティスについて: https://zenn.dev/pageo/articles/1f034563a917e3
        name_short = "product-a"
      }
    ])
  })

  default = {
    units = [
      {
        name_short = "product-a"
      }
    ]
  }
}

variable "account" {
  description = "AWS Organizations Account"
  sensitive   = false
  nullable    = false

  type = object({
    accounts = optional(list(object({
      resource_prefix = optional(string, "account-")
      name_short      = optional(string, "product-a-dev")
      # (Optional) When true, use name_short directly as the AWS resource name instead of the full naming convention (prefix + resource_prefix + name_short + suffix).
      # Useful for resources with naming constraints (e.g., AWS account name max 50 characters).
      # trueの場合、フルネーミング規則の代わりにname_shortをそのままAWSリソース名として使用する。
      # AWSアカウント名の最大50文字制限等、リソース名に文字数制限がある場合に有効。
      use_name_short_for_resource_name = optional(bool, false)
      email                            = optional(string, "aws+product-a-dev@example.com")
      # NOTE: null means "place at Organization root" (no OU assignment).
      # NOTE: nullは「OUに配置せずOrganizationのルートに配置する」を意味する。
      ou_name_short = optional(string, null)
      # (Optional) The name of an IAM role that Organizations automatically preconfigures in the new member account.
      role_name = optional(string, "OrganizationAccountAccessRole")
      # (Optional) If set to ALLOW, the new account enables IAM users to access account billing information.
      iam_user_access_to_billing = optional(string, "ALLOW")
      close_on_deletion = optional(object({
        non-prod = optional(bool, true)
        prod     = optional(bool, false)
      }), {})
      timeouts = optional(object({
        non-prod = optional(object({
          create = optional(string, "10m")
          update = optional(string, "10m")
          delete = optional(string, "10m")
        }), {})
        prod = optional(object({
          create = optional(string, "60m")
          update = optional(string, "60m")
          delete = optional(string, "60m")
        }), {})
      }), {})
      })), [
      {
        email         = "aws+product-a-dev@example.com"
        name_short    = "product-a-dev"
        ou_name_short = "product-a"
      }
    ])
  })

  validation {
    condition = alltrue([
      for acct in var.account.accounts : contains([
        "ALLOW",
        "DENY",
      ], acct.iam_user_access_to_billing)
    ])
    error_message = "account.iam_user_access_to_billingは次のいずれかを指定してください: ALLOW, DENY"
  }

  default = {
    accounts = [
      {
        email         = "aws+product-a-dev@example.com"
        name_short    = "product-a-dev"
        ou_name_short = "product-a"
      },
      {
        email         = "aws+product-a-stg@example.com"
        name_short    = "product-a-stg"
        ou_name_short = "product-a"
      },
      {
        email         = "aws+product-a-prod@example.com"
        name_short    = "product-a-prod"
        ou_name_short = "product-a"
      }
    ]
  }
}

variable "delegated_administrators" {
  description = "AWS Organizations delegated administrators / Organizations委任管理者"
  sensitive   = false
  nullable    = false

  type = object({
    administrators = optional(list(object({
      # (Required) 委任対象のアカウントのname_short(account変数で定義したname_short)
      # account_name_shortからアカウントIDが自動解決される
      account_name_short = string
      # (Required) 委任するAWSサービスのサービスプリンシパル(例: "sso.amazonaws.com")
      # refs: https://docs.aws.amazon.com/organizations/latest/userguide/orgs_integrate_services_list.html
      service_principal = string
    })), [])
  })

  default = {
    administrators = [
      {
        account_name_short = "platform"
        service_principal  = "sso.amazonaws.com"
      }
    ]
  }
}

variable "iam_admin_user" {
  description = "IAM admin user for the management account / 管理アカウント用のIAM管理者ユーザー"
  sensitive   = false
  nullable    = false

  type = object({
    resource_prefix = optional(string, "iam-user-")
    name_short      = optional(string, "aws-admin")
    # (Optional) When true, use name_short directly as the AWS resource name instead of the full naming convention (prefix + resource_prefix + name_short + suffix).
    # Useful for resources with naming constraints (e.g., IAM user name max 64 characters).
    # trueの場合、フルネーミング規則の代わりにname_shortをそのままAWSリソース名として使用する。
    # IAMユーザー名の最大64文字制限等、リソース名に文字数制限がある場合に有効。
    use_name_short_for_resource_name = optional(bool, false)
    # (Optional) Set of IAM policy ARNs to attach to the admin user.
    # 管理者ユーザーにアタッチするIAMポリシーARNのセット。
    policy_arns = optional(set(string), [
      "arn:aws:iam::aws:policy/AdministratorAccess",
    ])
    # (Optional) AWS account alias for the management account sign-in URL (e.g. "my-company-management").
    # 管理アカウントのサインインURLに使用するアカウントエイリアス。設定すると https://<alias>.signin.aws.amazon.com/console でログイン可能。
    # NOTE: null means "do not set an account alias". Setting a value creates a sign-in URL alias.
    # NOTE: nullは「アカウントエイリアスを設定しない」を意味する。値を設定するとサインインURL用エイリアスが作成される。
    account_alias = optional(string, null)
    # (Optional) Login profile settings for console access.
    # コンソールアクセス用のログインプロファイル設定。
    login_profile = optional(object({
      # (Optional) The length of the generated password. Defaults to 32.
      # 生成されるパスワードの長さ。デフォルトは32。
      password_length = optional(number, 32)
      # (Optional) Whether the user should be forced to reset the password on first login. Defaults to true.
      # 初回ログイン時にパスワード変更を強制するかどうか。デフォルトはtrue。
      password_reset_required = optional(bool, true)
    }), {})
  })

  default = {
    name_short = "aws-admin"
  }
}
