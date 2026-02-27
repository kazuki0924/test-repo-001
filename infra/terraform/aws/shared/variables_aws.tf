# AWS provider shared variable definitions
# AWS provider共通のvariable定義
#
# This file is automatically symlinked to ALL AWS infra modules, resource modules, and root modules
# when running terragrunt commands (e.g., `terragrunt run plan --all`).
# Changes to this file are reflected in every AWS module. Do not manually copy — symlinks are created
# by terragrunt hooks in root.hcl.
#
# 当ファイルはterragruntコマンド実行時(e.g. `terragrunt run plan --all`)に全AWS module配下の
# infra module・resource module・root moduleにsymbolic linkが自動作成されるため、
# 手動でコピーして用意する必要はありません。
# オリジナルのファイルの変更が常に全てのAWS moduleに反映されます。
#
# IMPORTANT: Variables used in resource modules (modules/resource/*/) MUST be defined in this
# provider-specific variables file (variables_aws.tf), NOT in module-specific variables files
# (variables_<module>.tf). Only variables_common.tf and variables_<provider>.tf are symlinked
# to resource modules. Module-specific files (e.g., variables_init.tf) are only symlinked to
# their corresponding infra modules and root modules.
#
# 重要: resource module(modules/resource/*/)で使用する変数は、module固有の変数ファイル
# (variables_<module>.tf)ではなく、当provider固有の変数ファイル(variables_aws.tf)に定義
# する必要があります。resource moduleにはvariables_common.tfとvariables_<provider>.tfのみが
# symlinkされるためです。module固有の変数ファイル(例: variables_init.tf)は対応するinfra module
# とroot moduleにのみsymlinkされます。
#
# Symlink targets:
#   infra/terraform/aws/shared/variables_aws.tf
#     -> infra/terraform/aws/environments/<env>/<module>/variables_aws.tf  (root module)
#     -> infra/terraform/aws/modules/<module>/variables_aws.tf             (infra module)
#     -> infra/terraform/aws/modules/resource/<type>/variables_aws.tf      (resource module)

variable "s3" {
  description = "Amazon Simple Storage Service(Amazon S3)"
  sensitive   = false
  nullable    = false

  type = object({
    buckets = optional(list(object({
      resource_prefix = optional(string, "s3-")
      name_short      = optional(string, "tfstate")
      # (Optional) When true, use name_short directly as the AWS resource name instead of the full naming convention (prefix + resource_prefix + name_short + suffix).
      # Useful for resources with naming constraints (e.g., S3 bucket name max 63 characters).
      # trueの場合、フルネーミング規則の代わりにname_shortをそのままAWSリソース名として使用する。
      # S3バケット名の最大63文字制限等、リソース名に文字数制限がある場合に有効。
      use_name_short_for_resource_name = optional(bool, false)
      usecase                          = optional(string, "tfstate") # determine which configs/policies to apply to by this attribute. e.g. lifecycle configs
      # NOTE: null means "no explicit policy list; use the default policy set determined by usecase".
      # NOTE: nullは「明示的なポリシーリストなし。usecaseに応じたデフォルトポリシーセットを使用」を意味する。
      policies = optional(list(string), null)

      access_log = optional(object({
        prefix = optional(string, "access/bucket/tfstate")
        bucket = optional(object({
          resource_prefix = optional(string, "s3-")
          name_short      = optional(string, "ops-log")
        }), {})
        # refs: https://docs.aws.amazon.com/AWSCloudFormation/latest/UserGuide/aws-properties-s3-bucket-partitionedprefix.html
        partition_date_source = optional(string, "DeliveryTime")
        lifecycle = optional(object({
          expiration = optional(object({
            days            = optional(number, 731) # 2 years
            noncurrent_days = optional(number, 30)
          }), {})
          delete = optional(object({
            days_after_initiation = optional(number, 7)
          }), {})
        }), {})
      }), {})

      ownership = optional(object({
        # refs: https://docs.aws.amazon.com/ja_jp/AWSCloudFormation/latest/UserGuide/aws-properties-s3-bucket-ownershipcontrolsrule.html
        object_ownership = optional(string, "BucketOwnerPreferred")
      }), {})

      force_destroy = optional(object({
        non-prod = optional(bool, true)
        prod     = optional(bool, false)
      }), {})

      timeouts = optional(object({
        non-prod = optional(object({
          create = optional(string, "10m")
          read   = optional(string, "10m")
          update = optional(string, "10m")
          delete = optional(string, "20m")
        }), {})
        prod = optional(object({
          create = optional(string, "20m") # terraform's default
          read   = optional(string, "20m") # terraform's default
          update = optional(string, "20m") # terraform's default
          delete = optional(string, "60m") # terraform's default
        }), {})
      }), {})
      })), [
      {
        name_short = "my-bucket"
        usecase    = "general"
        access_log = {
          bucket = {
            name_short = "ops-log"
          }
          prefix = "access/bucket/my-bucket"
        }
      }
    ])

    policy_sets = optional(object({
      default : optional(list(string), [
        "deny_outdated_tls",
        "deny_insecure_transport",
        "deny_unencrypted_object_uploads",
        "deny_incorrect_encryption_headers",
        "deny_incorrect_kms_key_sse",
        "allow_logging_s3_amazonaws_com",
        "allow_delivery_logs_amazonaws_com",
      ])
      # NOTE: terraform tfstate backend, ELB access logはAES-256のみ対応している
      tfstate : optional(list(string), [
        "deny_outdated_tls",
        "deny_insecure_transport",
        "deny_unencrypted_object_uploads",
        "deny_incorrect_encryption_headers",
        "allow_logging_s3_amazonaws_com",
        "allow_delivery_logs_amazonaws_com",
      ])
      elb : optional(list(string), [
        "deny_outdated_tls",
        "deny_insecure_transport",
        "allow_logging_s3_amazonaws_com",
        "allow_delivery_logs_amazonaws_com",
        "allow_elb_service_account",
      ])
    }), {})
  })

  validation {
    condition = alltrue([
      for bucket in var.s3.buckets : contains([
        "DeliveryTime",
        "EventTime",
      ], bucket.access_log.partition_date_source)
    ])
    error_message = "s3.partition_date_sourceは次のいずれかを指定してください: DeliveryTime, EventTime"
  }

  validation {
    condition = alltrue([
      for bucket in var.s3.buckets : contains([
        "ObjectWriter",
        "BucketOwnerPreferred",
        "BucketOwnerEnforced",
      ], bucket.ownership.object_ownership)
    ])
    error_message = "s3.ownership.object_ownershipは次のいずれかを指定してください: ObjectWriter, BucketOwnerPreferred, BucketOwnerEnforced"
  }

  # S3自体のアクセスログは`ops-log`バケットに集約する
  # e.g.
  # - ALBアクセスログはaccess-log-albに格納
  # - access-log-albのバケットアクセスログはops-logに格納
  # - tfstateのバケットアクセスログはops-logに格納
  # - ops-log自身のバケットアクセスログもops-logに格納
  default = {
    buckets = [
      {
        name_short = "tfstate"
        usecase    = "tfstate"
        access_log = {
          bucket = {
            name_short = "ops-log"
          }
          prefix = "access/bucket/tfstate"
        }
      },
      {
        name_short = "ops-log"
        usecase    = "log"
        access_log = {
          bucket = {
            name_short = "ops-log"
          }
          prefix = "access/bucket/ops-log"
        }
      },
    ]
    policy_sets = {}
  }
}

variable "kms" {
  description = "AWS Key Management Service"
  sensitive   = false
  nullable    = true

  type = object({
    keys = optional(list(object({
      primary = optional(object({
        resource_prefix = optional(string, "kms-")
        # (Required) Short identifier for the key. Override for your use case.
        name_short = optional(string, "sops")
        # (Optional) When true, use name_short directly as the AWS resource name instead of the full naming convention.
        # trueの場合、フルネーミング規則の代わりにname_shortをそのままAWSリソース名として使用する。
        use_name_short_for_resource_name = optional(bool, false)
        deletion_window_in_days = optional(object({
          non-prod = optional(number, 7)
          prod     = optional(number, 30)
        }), {})
      }), {})
      replica = optional(object({
        resource_prefix = optional(string, "kms-replica-")
        # (Required) Short identifier for the replica key. Override for your use case.
        name_short = optional(string, "sops")
        # (Optional) When true, use name_short directly as the AWS resource name instead of the full naming convention.
        # trueの場合、フルネーミング規則の代わりにname_shortをそのままAWSリソース名として使用する。
        use_name_short_for_resource_name = optional(bool, false)
        # NOTE: null means "do not create a replica key". Setting an object enables replica key creation.
        # NOTE: nullは「レプリカキーを作成しない」を意味する。オブジェクトを設定するとレプリカキーが作成される。
        deletion_window_in_days = optional(object({
          non-prod = optional(number, 7)
          prod     = optional(number, 30)
        }), null)
      }), {})
      })), [
      {
        primary = {
          name_short = "sops"
        }
      }
    ])
  })

  default = {
    keys = [{
      primary = {
        name_short = "sops"
      }
    }]
  }
}
