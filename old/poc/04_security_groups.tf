locals {
  sg_alb = merge(var.security_groups.alb, {
    name = var.security_groups.alb.use_name_short_for_resource_name ? var.security_groups.alb.name_short : "${var.common.prefix}${var.security_groups.alb.resource_prefix}${var.security_groups.alb.name_short}${var.common.suffix}"
  })
  sg_ecs = merge(var.security_groups.ecs, {
    name = var.security_groups.ecs.use_name_short_for_resource_name ? var.security_groups.ecs.name_short : "${var.common.prefix}${var.security_groups.ecs.resource_prefix}${var.security_groups.ecs.name_short}${var.common.suffix}"
  })
  sg_aurora = merge(var.security_groups.aurora, {
    name = var.security_groups.aurora.use_name_short_for_resource_name ? var.security_groups.aurora.name_short : "${var.common.prefix}${var.security_groups.aurora.resource_prefix}${var.security_groups.aurora.name_short}${var.common.suffix}"
  })
}

# [VPC (Virtual Private Cloud)]
# Provides a security group resource for the Application Load Balancer.
# ALB用のセキュリティグループ。HTTP/HTTPSのインバウンドを全許可し、外部からのWebアクセスを受け付ける。

resource "aws_security_group" "alb" {
  # refs: https://registry.terraform.io/providers/hashicorp/aws/latest/docs/resources/security_group

  # (Optional, Forces new resource) Name of the security group.
  name = local.sg_alb.name

  # (Optional, Forces new resource) Security group description. Defaults to "Managed by Terraform". Cannot be "".
  description = var.security_groups.alb.description

  # (Optional, Forces new resource) VPC ID. Defaults to the region's default VPC.
  vpc_id = aws_vpc.this.id

  # (Optional) Instruct Terraform to revoke all of the Security Groups attached ingress and egress rules before deleting the rule itself. Default false.
  revoke_rules_on_delete = false

  # Ingress: Allow HTTP from anywhere
  ingress {
    description      = "Allow HTTP inbound"
    from_port        = 80
    to_port          = 80
    protocol         = "tcp"
    cidr_blocks      = ["0.0.0.0/0"]
    ipv6_cidr_blocks = ["::/0"]
  }

  # Ingress: Allow HTTPS from anywhere
  ingress {
    description      = "Allow HTTPS inbound"
    from_port        = 443
    to_port          = 443
    protocol         = "tcp"
    cidr_blocks      = ["0.0.0.0/0"]
    ipv6_cidr_blocks = ["::/0"]
  }

  # Egress: Allow all outbound
  egress {
    description      = "Allow all outbound"
    from_port        = 0
    to_port          = 0
    protocol         = "-1"
    cidr_blocks      = ["0.0.0.0/0"]
    ipv6_cidr_blocks = ["::/0"]
  }

  # (Optional) Map of tags to assign to the resource.
  tags = {
    Name      = local.sg_alb.name
    NameShort = var.security_groups.alb.name_short
  }

  lifecycle {
    create_before_destroy = true
    ignore_changes = [
      tags["CreatedAt"],
      tags["CreatedDate"]
    ]
  }
}

# Provides a security group resource for ECS backend containers.
# ECSコンテナ用のセキュリティグループ。ALBからのコンテナポートのみインバウンドを許可し、外部からの直接アクセスを遮断する。
resource "aws_security_group" "ecs" {
  # refs: https://registry.terraform.io/providers/hashicorp/aws/latest/docs/resources/security_group

  # (Optional, Forces new resource) Name of the security group.
  name = local.sg_ecs.name

  # (Optional, Forces new resource) Security group description. Defaults to "Managed by Terraform". Cannot be "".
  description = var.security_groups.ecs.description

  # (Optional, Forces new resource) VPC ID. Defaults to the region's default VPC.
  vpc_id = aws_vpc.this.id

  # (Optional) Instruct Terraform to revoke all of the Security Groups attached ingress and egress rules before deleting the rule itself. Default false.
  revoke_rules_on_delete = false

  # Ingress: Allow traffic from ALB on the backend container port
  ingress {
    description     = "Allow inbound from ALB"
    from_port       = var.ecs.backend.container_port
    to_port         = var.ecs.backend.container_port
    protocol        = "tcp"
    security_groups = [aws_security_group.alb.id]
  }

  # Egress: Allow all outbound (for pulling images, etc.)
  egress {
    description      = "Allow all outbound"
    from_port        = 0
    to_port          = 0
    protocol         = "-1"
    cidr_blocks      = ["0.0.0.0/0"]
    ipv6_cidr_blocks = ["::/0"]
  }

  # (Optional) Map of tags to assign to the resource.
  tags = {
    Name      = local.sg_ecs.name
    NameShort = var.security_groups.ecs.name_short
  }

  lifecycle {
    create_before_destroy = true
    ignore_changes = [
      tags["CreatedAt"],
      tags["CreatedDate"]
    ]
  }
}

# Provides a security group resource for Aurora PostgreSQL cluster.
# Aurora PostgreSQLクラスター用のセキュリティグループ。ECSタスクからのPostgreSQLポートのみインバウンドを許可し、外部からの直接アクセスを遮断する。
resource "aws_security_group" "aurora" {
  # refs: https://registry.terraform.io/providers/hashicorp/aws/latest/docs/resources/security_group

  # (Optional, Forces new resource) Name of the security group.
  name = local.sg_aurora.name

  # (Optional, Forces new resource) Security group description. Defaults to "Managed by Terraform". Cannot be "".
  description = var.security_groups.aurora.description

  # (Optional, Forces new resource) VPC ID. Defaults to the region's default VPC.
  vpc_id = aws_vpc.this.id

  # (Optional) Instruct Terraform to revoke all of the Security Groups attached ingress and egress rules before deleting the rule itself. Default false.
  revoke_rules_on_delete = false

  # Ingress: Allow traffic from ECS tasks on the PostgreSQL port
  ingress {
    description     = "Allow inbound from ECS tasks"
    from_port       = var.aurora_pg.port
    to_port         = var.aurora_pg.port
    protocol        = "tcp"
    security_groups = [aws_security_group.ecs.id]
  }

  # Egress: Allow all outbound
  egress {
    description      = "Allow all outbound"
    from_port        = 0
    to_port          = 0
    protocol         = "-1"
    cidr_blocks      = ["0.0.0.0/0"]
    ipv6_cidr_blocks = ["::/0"]
  }

  # (Optional) Map of tags to assign to the resource.
  tags = {
    Name      = local.sg_aurora.name
    NameShort = var.security_groups.aurora.name_short
  }

  lifecycle {
    create_before_destroy = true
    ignore_changes = [
      tags["CreatedAt"],
      tags["CreatedDate"]
    ]
  }
}

# ============================================================================
# The following resources are commented out as there is no current use case.
# Uncomment and add corresponding variables as needed.
# 以下のリソースは現時点でユースケースがないためコメントアウト。
# 必要に応じてコメントを外し、対応するvariableを追加して使用してください。
# ============================================================================

# [VPC (Virtual Private Cloud)]
# Provides a VPC security group rule resource for managing individual ingress/egress rules.
# セキュリティグループのインバウンド・アウトバウンドルールを個別リソースとして管理する。
# refs: https://registry.terraform.io/providers/hashicorp/aws/latest/docs/resources/vpc_security_group_ingress_rule
# Purpose: Manage individual security group rules as separate resources for more granular lifecycle control.
# 用途: セキュリティグループルールを個別のリソースとして管理し、ルール単位での追加・削除を容易にする場合に使用する。
# Commented out: Inline rules within the security group resource are sufficient for the current simple rule set.
# コメントアウト理由: 現時点ではセキュリティグループ内のインラインルールで十分な簡易なルール構成のため不要。
#
# resource "aws_vpc_security_group_ingress_rule" "example" {
#   # refs: https://registry.terraform.io/providers/hashicorp/aws/latest/docs/resources/vpc_security_group_ingress_rule
#
#   # (Required) The ID of the security group.
#   security_group_id = aws_security_group.alb.id
#
#   # (Optional) The source CIDR range.
#   cidr_ipv4 = "0.0.0.0/0"
#
#   # (Required) The IP protocol name or number.
#   ip_protocol = "tcp"
#
#   # (Optional) The start of port range for the TCP/UDP protocols.
#   from_port = 443
#
#   # (Optional) The end of port range for the TCP/UDP protocols.
#   to_port = 443
# }
