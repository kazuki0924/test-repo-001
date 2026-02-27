# [VPC (Virtual Private Cloud)]
# Provides a security group resource for ALB and ECS.
# ALBとECSタスクそれぞれのセキュリティグループを管理する。ALBはHTTP/HTTPSを受け付け、ECSタスクはALBからの通信のみを許可する。

locals {
  sg_alb = {
    name = var.security_groups.alb.use_name_short_for_resource_name ? var.security_groups.alb.name_short : "${var.common.prefix}${var.security_groups.alb.resource_prefix}${var.security_groups.alb.name_short}${var.common.suffix}"
  }
  sg_ecs = {
    name = var.security_groups.ecs.use_name_short_for_resource_name ? var.security_groups.ecs.name_short : "${var.common.prefix}${var.security_groups.ecs.resource_prefix}${var.security_groups.ecs.name_short}${var.common.suffix}"
  }
}

# Security group for the Application Load Balancer.
# ALB用セキュリティグループ。インターネットからのHTTP/HTTPSトラフィックを受け付ける。
resource "aws_security_group" "alb" {
  # refs: https://registry.terraform.io/providers/hashicorp/aws/latest/docs/resources/security_group

  # (Optional, Forces new resource) Name of the security group. If omitted, Terraform will assign a random, unique name.
  name = local.sg_alb.name

  # (Optional) Security group description. Defaults to Managed by Terraform.
  description = var.security_groups.alb.description

  # (Optional, Forces new resource) VPC ID. Defaults to the region's default VPC.
  vpc_id = aws_vpc.this.id

  # (Optional) A map of tags to assign to the resource.
  tags = {
    Name      = local.sg_alb.name
    NameShort = var.security_groups.alb.name_short
  }

  lifecycle {
    ignore_changes = [
      tags["CreatedAt"],
      tags["CreatedDate"]
    ]
  }
}

# [VPC (Virtual Private Cloud)]
# Provides a VPC security group ingress rule resource for ALB HTTP.
# ALBへのHTTP(ポート80)インバウンドルール。
resource "aws_vpc_security_group_ingress_rule" "alb_http" {
  # refs: https://registry.terraform.io/providers/hashicorp/aws/latest/docs/resources/vpc_security_group_ingress_rule

  # (Required) The ID of the security group.
  security_group_id = aws_security_group.alb.id

  # (Optional) The source IPv4 CIDR range.
  cidr_ipv4 = "0.0.0.0/0"

  # (Optional) The start of port range for the TCP and UDP protocols, or an ICMP/ICMPv6 type.
  from_port = 80

  # (Optional) The end of port range for the TCP and UDP protocols, or an ICMP/ICMPv6 code.
  to_port = 80

  # (Required) The IP protocol name or number.
  ip_protocol = "tcp"

  # (Optional) The security group rule description.
  description = "Allow HTTP from anywhere"

  # (Optional) A map of tags to assign to the resource.
  tags = {
    Name      = "${local.sg_alb.name}-http"
    NameShort = "${var.security_groups.alb.name_short}-http"
  }

  lifecycle {
    ignore_changes = [
      tags["CreatedAt"],
      tags["CreatedDate"]
    ]
  }
}

# [VPC (Virtual Private Cloud)]
# Provides a VPC security group ingress rule resource for ALB HTTPS.
# ALBへのHTTPS(ポート443)インバウンドルール。
resource "aws_vpc_security_group_ingress_rule" "alb_https" {
  # refs: https://registry.terraform.io/providers/hashicorp/aws/latest/docs/resources/vpc_security_group_ingress_rule

  # (Required) The ID of the security group.
  security_group_id = aws_security_group.alb.id

  # (Optional) The source IPv4 CIDR range.
  cidr_ipv4 = "0.0.0.0/0"

  # (Optional) The start of port range for the TCP and UDP protocols, or an ICMP/ICMPv6 type.
  from_port = 443

  # (Optional) The end of port range for the TCP and UDP protocols, or an ICMP/ICMPv6 code.
  to_port = 443

  # (Required) The IP protocol name or number.
  ip_protocol = "tcp"

  # (Optional) The security group rule description.
  description = "Allow HTTPS from anywhere"

  # (Optional) A map of tags to assign to the resource.
  tags = {
    Name      = "${local.sg_alb.name}-https"
    NameShort = "${var.security_groups.alb.name_short}-https"
  }

  lifecycle {
    ignore_changes = [
      tags["CreatedAt"],
      tags["CreatedDate"]
    ]
  }
}

# [VPC (Virtual Private Cloud)]
# Provides a VPC security group egress rule resource for ALB.
# ALBからの全アウトバウンド通信を許可するルール。
resource "aws_vpc_security_group_egress_rule" "alb" {
  # refs: https://registry.terraform.io/providers/hashicorp/aws/latest/docs/resources/vpc_security_group_egress_rule

  # (Required) The ID of the security group.
  security_group_id = aws_security_group.alb.id

  # (Optional) The destination IPv4 CIDR range.
  cidr_ipv4 = "0.0.0.0/0"

  # (Required) The IP protocol name or number. Use -1 to specify all protocols.
  ip_protocol = "-1"

  # (Optional) The security group rule description.
  description = "Allow all outbound traffic"

  # (Optional) A map of tags to assign to the resource.
  tags = {
    Name      = "${local.sg_alb.name}-egress"
    NameShort = "${var.security_groups.alb.name_short}-egress"
  }

  lifecycle {
    ignore_changes = [
      tags["CreatedAt"],
      tags["CreatedDate"]
    ]
  }
}

# Security group for ECS Fargate tasks.
# ECSタスク用セキュリティグループ。ALBからのコンテナポートへの通信のみを許可する。
resource "aws_security_group" "ecs" {
  # refs: https://registry.terraform.io/providers/hashicorp/aws/latest/docs/resources/security_group

  # (Optional, Forces new resource) Name of the security group.
  name = local.sg_ecs.name

  # (Optional) Security group description.
  description = var.security_groups.ecs.description

  # (Optional, Forces new resource) VPC ID.
  vpc_id = aws_vpc.this.id

  # (Optional) A map of tags to assign to the resource.
  tags = {
    Name      = local.sg_ecs.name
    NameShort = var.security_groups.ecs.name_short
  }

  lifecycle {
    ignore_changes = [
      tags["CreatedAt"],
      tags["CreatedDate"]
    ]
  }
}

# [VPC (Virtual Private Cloud)]
# Provides a VPC security group ingress rule resource for ECS tasks from ALB.
# ALBからECSタスクのコンテナポートへのインバウンドルール。
resource "aws_vpc_security_group_ingress_rule" "ecs_from_alb" {
  # refs: https://registry.terraform.io/providers/hashicorp/aws/latest/docs/resources/vpc_security_group_ingress_rule

  # (Required) The ID of the security group.
  security_group_id = aws_security_group.ecs.id

  # (Optional) The security group that is the source. Cannot be used with cidr_ipv4.
  referenced_security_group_id = aws_security_group.alb.id

  # (Optional) The start of port range for the TCP and UDP protocols, or an ICMP/ICMPv6 type.
  from_port = var.ecs.backend.container_port

  # (Optional) The end of port range for the TCP and UDP protocols, or an ICMP/ICMPv6 code.
  to_port = var.ecs.backend.container_port

  # (Required) The IP protocol name or number.
  ip_protocol = "tcp"

  # (Optional) The security group rule description.
  description = "Allow traffic from ALB"

  # (Optional) A map of tags to assign to the resource.
  tags = {
    Name      = "${local.sg_ecs.name}-from-alb"
    NameShort = "${var.security_groups.ecs.name_short}-from-alb"
  }

  lifecycle {
    ignore_changes = [
      tags["CreatedAt"],
      tags["CreatedDate"]
    ]
  }
}

# [VPC (Virtual Private Cloud)]
# Provides a VPC security group egress rule resource for ECS tasks.
# ECSタスクからの全アウトバウンド通信を許可するルール。ECRイメージのプルやAPI外部呼び出しに必要。
resource "aws_vpc_security_group_egress_rule" "ecs" {
  # refs: https://registry.terraform.io/providers/hashicorp/aws/latest/docs/resources/vpc_security_group_egress_rule

  # (Required) The ID of the security group.
  security_group_id = aws_security_group.ecs.id

  # (Optional) The destination IPv4 CIDR range.
  cidr_ipv4 = "0.0.0.0/0"

  # (Required) The IP protocol name or number. Use -1 to specify all protocols.
  ip_protocol = "-1"

  # (Optional) The security group rule description.
  description = "Allow all outbound traffic"

  # (Optional) A map of tags to assign to the resource.
  tags = {
    Name      = "${local.sg_ecs.name}-egress"
    NameShort = "${var.security_groups.ecs.name_short}-egress"
  }

  lifecycle {
    ignore_changes = [
      tags["CreatedAt"],
      tags["CreatedDate"]
    ]
  }
}
