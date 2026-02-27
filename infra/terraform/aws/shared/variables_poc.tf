# Module-specific variable definitions for the "poc" module
# pocモジュール固有のvariable定義
#
# This file is automatically symlinked to the poc infra module and its root module
# when running terragrunt commands (e.g., `terragrunt run plan --all`).
# Changes to this file are reflected in the poc module only. Do not manually copy — symlinks
# are created by terragrunt hooks in root.hcl.
#
# Note: This file is NOT symlinked to resource modules (modules/resource/*/).
# Variables needed by resource modules must be defined in variables_aws.tf instead.
#
# 当ファイルはterragruntコマンド実行時(e.g. `terragrunt run plan --all`)にpocのinfra moduleと
# root moduleにsymbolic linkが自動作成されるため、手動でコピーして用意する必要はありません。
# オリジナルのファイルの変更がpoc moduleに自動的に反映されます。
#
# 注意: 当ファイルはresource module(modules/resource/*/)にはsymlinkされません。
# resource moduleで使用する変数はvariables_aws.tfに定義してください。

variable "route53_zone_id" {
  description = "The Route 53 hosted zone ID for DNS records (ACM validation, CloudFront alias). Can come from dns_delegated or dns_root module. Empty string disables custom domain features."
  sensitive   = false
  nullable    = false
  type        = string

  validation {
    condition     = var.route53_zone_id == "" || can(regex("^Z[A-Z0-9]+$", var.route53_zone_id))
    error_message = "route53_zone_idは空文字列または有効なRoute 53ホストゾーンID形式で指定してください(例: Z1234567890ABC)"
  }

  default = ""
}

variable "domain_name" {
  description = "The primary domain name for the POC environment (e.g., dev.example.com or example.com). Empty string disables custom domain features and uses CloudFront default domain."
  sensitive   = false
  nullable    = false
  type        = string

  validation {
    condition     = var.domain_name == "" || can(regex("^[a-z0-9][a-z0-9.-]+[a-z0-9]$", var.domain_name))
    error_message = "domain_nameは空文字列または有効なドメイン名形式で指定してください"
  }

  default = ""
}

variable "vpc" {
  description = "Amazon Virtual Private Cloud (VPC) configuration for the POC module"
  sensitive   = false
  nullable    = false

  # --------------------------------------------------------------------------------------------------
  # CIDR設計の判断根拠 (CIDR Design Decisions)
  # --------------------------------------------------------------------------------------------------
  #
  # [判断根拠 / Reasoning]
  #   - POCモジュールはシンプルさと迅速な検証を優先する。VPC CIDRとサブネットCIDRを動的に
  #     算出(cidrsubnet関数)することで、変数定義を最小限に抑えている
  #   - サブネットCIDRはcidrsubnet(vpc.cidr_block, 8, index)で自動計算される:
  #     - パブリックサブネット:  10.0.0.0/24, 10.0.1.0/24  (index 0, 1)
  #     - プライベートサブネット: 10.0.10.0/24, 10.0.11.0/24 (index 10, 11)
  #   - パブリックとプライベートのインデックスを10離すことで、将来のサブネット追加時に
  #     CIDRが衝突するリスクを回避している
  #   - /16のVPC CIDRは最大65,536個のIPアドレスを提供し、POC環境には十分な余裕がある
  #   - 各/24サブネットは254個の使用可能ホストアドレスを提供する
  #     (AWSは各サブネットで5つのIPを予約するため、実質251個)
  #
  # [事実 / Facts]
  #   - RFC 1918で定義されたプライベートIPアドレス範囲:
  #     - 10.0.0.0/8     (10.0.0.0 – 10.255.255.255)   : 16,777,216アドレス
  #     - 172.16.0.0/12  (172.16.0.0 – 172.31.255.255)  : 1,048,576アドレス
  #     - 192.168.0.0/16 (192.168.0.0 – 192.168.255.255): 65,536アドレス
  #   - AWSのVPC CIDRブロック制約: /16(最大)〜 /28(最小)
  #   - ALBは最低2つのAZにまたがるサブネットを必要とする(AWS要件)
  #   - AWSは各サブネットで以下の5つのIPアドレスを予約する:
  #     - .0 ネットワークアドレス
  #     - .1 VPCルーター
  #     - .2 DNSサーバー
  #     - .3 将来の利用のためAWSが予約
  #     - .255 ブロードキャストアドレス
  #   - VPCピアリングやTransit Gatewayで接続する場合、CIDR範囲の重複は不可
  #
  # [代替案 / Alternatives]
  #   1. 172.16.0.0/16 (wipモジュールで採用):
  #      - 利点: 10.0.0.0/8範囲を社内ネットワークで使用している場合、VPN/ピアリング時の
  #        CIDR衝突を回避できる
  #      - 欠点: 10.x.x.xに比べて慣習的にあまり使われないため、チームの学習コストがやや高い
  #   2. 192.168.0.0/16:
  #      - 利点: 小規模環境やホームネットワークで馴染みがある
  #      - 欠点: /16が最大範囲のため拡張性に制約がある。家庭用ルーターとの衝突リスクが高い
  #   3. より小さいVPC CIDR (例: 10.0.0.0/20):
  #      - 利点: IPアドレス空間を節約でき、複数VPCの共存が容易
  #      - 欠点: POCモジュールでは不要な複雑さ。将来のサブネット追加に制約が出る可能性
  #   4. サブネットCIDRを静的に定義 (wipモジュールのアプローチ):
  #      - 利点: 各サブネットのCIDRが変数で明示されるため可読性が高い。
  #        サブネットごとに異なるサイズ(/24, /22等)を柔軟に設定可能
  #      - 欠点: 変数定義が冗長になる。サブネット数の変更時に変数も同時に更新が必要
  #
  # --------------------------------------------------------------------------------------------------

  type = object({
    resource_prefix = optional(string, "vpc-")
    name_short      = optional(string, "poc")
    # (Optional) When true, use name_short directly as the AWS resource name instead of the full naming convention.
    # trueの場合、フルネーミング規則の代わりにname_shortをそのままAWSリソース名として使用する。
    use_name_short_for_resource_name = optional(bool, false)
    cidr_block                       = optional(string, "10.0.0.0/16")
    enable_dns_hostnames             = optional(bool, true)
    enable_dns_support               = optional(bool, true)
    public_subnet_count              = optional(number, 2)
    private_subnet_count             = optional(number, 2)
  })

  validation {
    condition     = can(cidrhost(var.vpc.cidr_block, 0))
    error_message = "vpc.cidr_blockは有効なCIDRブロックを指定してください"
  }

  validation {
    condition     = var.vpc.public_subnet_count >= 2
    error_message = "vpc.public_subnet_countはALBの要件として2以上を指定してください"
  }

  validation {
    condition     = var.vpc.private_subnet_count >= 2
    error_message = "vpc.private_subnet_countは冗長性のため2以上を指定してください"
  }

  default = {
    name_short = "poc"
    cidr_block = "10.0.0.0/16"
  }
}

variable "s3_frontend" {
  description = "Amazon S3 bucket configuration for frontend static assets"
  sensitive   = false
  nullable    = false

  type = object({
    resource_prefix                  = optional(string, "s3-")
    name_short                       = optional(string, "frontend")
    use_name_short_for_resource_name = optional(bool, false)

    force_destroy = optional(object({
      non-prod = optional(bool, true)
      prod     = optional(bool, false)
    }), {})

    timeouts = optional(object({
      non-prod = optional(object({
        create = optional(string, "10m")
        update = optional(string, "10m")
        delete = optional(string, "20m")
      }), {})
      prod = optional(object({
        create = optional(string, "20m")
        update = optional(string, "20m")
        delete = optional(string, "60m")
      }), {})
    }), {})
  })

  default = {
    name_short = "frontend"
  }
}

variable "acm" {
  description = "AWS Certificate Manager (ACM) configuration"
  sensitive   = false
  nullable    = false

  type = object({
    resource_prefix                  = optional(string, "acm-")
    name_short                       = optional(string, "poc")
    use_name_short_for_resource_name = optional(bool, false)

    timeouts = optional(object({
      non-prod = optional(object({
        create = optional(string, "30m")
      }), {})
      prod = optional(object({
        create = optional(string, "60m")
      }), {})
    }), {})
  })

  default = {
    name_short = "poc"
  }
}

variable "security_groups" {
  description = "Security Groups configuration for ALB and ECS"
  sensitive   = false
  nullable    = false

  type = object({
    alb = optional(object({
      resource_prefix                  = optional(string, "sg-alb-")
      name_short                       = optional(string, "poc")
      use_name_short_for_resource_name = optional(bool, false)
      description                      = optional(string, "Security group for POC ALB")
    }), {})

    ecs = optional(object({
      resource_prefix                  = optional(string, "sg-ecs-")
      name_short                       = optional(string, "poc")
      use_name_short_for_resource_name = optional(bool, false)
      description                      = optional(string, "Security group for POC ECS tasks")
    }), {})
  })

  default = {
    alb = {
      name_short = "poc"
    }
    ecs = {
      name_short = "poc"
    }
  }
}

variable "alb" {
  description = "Application Load Balancer (ALB) configuration"
  sensitive   = false
  nullable    = false

  type = object({
    resource_prefix                  = optional(string, "alb-")
    name_short                       = optional(string, "poc")
    use_name_short_for_resource_name = optional(bool, false)
    internal                         = optional(bool, false)

    deletion_protection = optional(object({
      non-prod = optional(bool, false)
      prod     = optional(bool, true)
    }), {})

    target_group = optional(object({
      resource_prefix                  = optional(string, "tg-")
      name_short                       = optional(string, "poc-backend")
      use_name_short_for_resource_name = optional(bool, true)
    }), {})

    timeouts = optional(object({
      non-prod = optional(object({
        create = optional(string, "10m")
        update = optional(string, "10m")
        delete = optional(string, "10m")
      }), {})
      prod = optional(object({
        create = optional(string, "30m")
        update = optional(string, "30m")
        delete = optional(string, "30m")
      }), {})
    }), {})
  })

  default = {
    name_short = "poc"
  }
}

variable "ecs" {
  description = "Amazon Elastic Container Service (ECS) configuration"
  sensitive   = false
  nullable    = false

  type = object({
    resource_prefix                  = optional(string, "ecs-")
    cluster_name_short               = optional(string, "poc")
    use_name_short_for_resource_name = optional(bool, false)
    container_insights               = optional(bool, false)

    backend = optional(object({
      name_short                       = optional(string, "backend")
      use_name_short_for_resource_name = optional(bool, false)
      container_port                   = optional(number, 8080)
      cpu                              = optional(string, "256")
      memory                           = optional(string, "512")
      desired_count                    = optional(number, 1)
      image_tag_mutability             = optional(string, "MUTABLE")
      log_retention_days               = optional(number, 7)
    }), {})
  })

  validation {
    condition     = contains(["256", "512", "1024", "2048", "4096"], var.ecs.backend.cpu)
    error_message = "ecs.backend.cpuは次のいずれかを指定してください: 256, 512, 1024, 2048, 4096"
  }

  validation {
    condition     = contains(["512", "1024", "2048", "3072", "4096", "5120", "6144", "7168", "8192"], var.ecs.backend.memory)
    error_message = "ecs.backend.memoryは次のいずれかを指定してください: 512, 1024, 2048, 3072, 4096, 5120, 6144, 7168, 8192"
  }

  validation {
    condition     = contains(["MUTABLE", "IMMUTABLE"], var.ecs.backend.image_tag_mutability)
    error_message = "ecs.backend.image_tag_mutabilityは次のいずれかを指定してください: MUTABLE, IMMUTABLE"
  }

  default = {
    cluster_name_short = "poc"
  }
}

variable "cloudfront" {
  description = "Amazon CloudFront distribution configuration"
  sensitive   = false
  nullable    = false

  type = object({
    resource_prefix                  = optional(string, "cf-")
    name_short                       = optional(string, "poc")
    use_name_short_for_resource_name = optional(bool, false)
    price_class                      = optional(string, "PriceClass_200")

    oac = optional(object({
      resource_prefix                  = optional(string, "oac-")
      name_short                       = optional(string, "poc-frontend")
      use_name_short_for_resource_name = optional(bool, false)
    }), {})
  })

  validation {
    condition     = contains(["PriceClass_All", "PriceClass_200", "PriceClass_100"], var.cloudfront.price_class)
    error_message = "cloudfront.price_classは次のいずれかを指定してください: PriceClass_All, PriceClass_200, PriceClass_100"
  }

  default = {
    name_short = "poc"
  }
}

