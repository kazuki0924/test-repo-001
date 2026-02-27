# [VPC (Virtual Private Cloud)]
# Provides a VPC resource.
# POCアプリケーション全体のネットワーク基盤となるVPCを作成する。パブリックサブネット(ALB用)とプライベートサブネット(ECSタスク用)で構成される。

locals {
  vpc = {
    name = var.vpc.use_name_short_for_resource_name ? var.vpc.name_short : "${var.common.prefix}${var.vpc.resource_prefix}${var.vpc.name_short}${var.common.suffix}"
  }

  # Subnet CIDRs are computed from the VPC CIDR block using cidrsubnet.
  # Public subnets use indices 0..N-1, private subnets use indices 10..10+N-1.
  # パブリックサブネットはインデックス0〜N-1、プライベートサブネットは10〜10+N-1で自動計算。
  # インデックスを10離すことで将来のサブネット追加時にCIDRが衝突するリスクを回避する。
  public_subnets = [
    for i in range(var.vpc.public_subnet_count) : {
      az         = data.aws_availability_zones.available.names[i]
      cidr_block = cidrsubnet(var.vpc.cidr_block, 8, i)
      index      = i
    }
  ]
  private_subnets = [
    for i in range(var.vpc.private_subnet_count) : {
      az         = data.aws_availability_zones.available.names[i]
      cidr_block = cidrsubnet(var.vpc.cidr_block, 8, 10 + i)
      index      = i
    }
  ]
}

resource "aws_vpc" "this" {
  # refs: https://registry.terraform.io/providers/hashicorp/aws/latest/docs/resources/vpc

  # (Optional) The IPv4 CIDR block for the VPC. CIDR can be explicitly set or it can be derived from IPAM using ipv4_netmask_length.
  cidr_block = var.vpc.cidr_block

  # (Optional) A boolean flag to enable/disable DNS hostnames in the VPC. Defaults false.
  enable_dns_hostnames = var.vpc.enable_dns_hostnames

  # (Optional) A boolean flag to enable/disable DNS support in the VPC. Defaults to true.
  enable_dns_support = var.vpc.enable_dns_support

  # (Optional) A tenancy option for instances launched into the VPC.
  instance_tenancy = "default"

  # (Optional) Requests an Amazon-provided IPv6 CIDR block with a /56 prefix length for the VPC.
  assign_generated_ipv6_cidr_block = false

  # (Optional) A map of tags to assign to the resource.
  tags = {
    Name      = local.vpc.name
    NameShort = var.vpc.name_short
  }

  lifecycle {
    ignore_changes = [
      tags["CreatedAt"],
      tags["CreatedDate"]
    ]
  }
}

# [VPC (Virtual Private Cloud)]
# Provides a VPC subnet resource for public subnets (ALB).
# ALBを配置するパブリックサブネット。インターネットゲートウェイ経由で外部通信可能。
resource "aws_subnet" "public" {
  # refs: https://registry.terraform.io/providers/hashicorp/aws/latest/docs/resources/subnet
  count = var.vpc.public_subnet_count

  # (Optional, Forces new resource) The VPC ID.
  vpc_id = aws_vpc.this.id

  # (Optional) The IPv4 CIDR block for the subnet.
  cidr_block = local.public_subnets[count.index].cidr_block

  # (Optional) The AZ for the subnet.
  availability_zone = local.public_subnets[count.index].az

  # (Optional) Specify true to indicate that instances launched into the subnet should be assigned a public IP address.
  map_public_ip_on_launch = true

  # (Optional) A map of tags to assign to the resource.
  tags = {
    Name      = "${local.vpc.name}-public-${local.public_subnets[count.index].az}"
    NameShort = "${var.vpc.name_short}-public-${local.public_subnets[count.index].az}"
  }

  lifecycle {
    ignore_changes = [
      tags["CreatedAt"],
      tags["CreatedDate"]
    ]
  }
}

# [VPC (Virtual Private Cloud)]
# Provides a VPC subnet resource for private subnets (ECS tasks).
# ECSタスクを配置するプライベートサブネット。NATゲートウェイ経由で外部通信する。
resource "aws_subnet" "private" {
  # refs: https://registry.terraform.io/providers/hashicorp/aws/latest/docs/resources/subnet
  count = var.vpc.private_subnet_count

  # (Optional, Forces new resource) The VPC ID.
  vpc_id = aws_vpc.this.id

  # (Optional) The IPv4 CIDR block for the subnet.
  cidr_block = local.private_subnets[count.index].cidr_block

  # (Optional) The AZ for the subnet.
  availability_zone = local.private_subnets[count.index].az

  # (Optional) Specify true to indicate that instances launched into the subnet should be assigned a public IP address.
  map_public_ip_on_launch = false

  # (Optional) A map of tags to assign to the resource.
  tags = {
    Name      = "${local.vpc.name}-private-${local.private_subnets[count.index].az}"
    NameShort = "${var.vpc.name_short}-private-${local.private_subnets[count.index].az}"
  }

  lifecycle {
    ignore_changes = [
      tags["CreatedAt"],
      tags["CreatedDate"]
    ]
  }
}

# [VPC (Virtual Private Cloud)]
# Provides a resource to create a VPC Internet Gateway.
# VPCのパブリックサブネットからインターネットへのアウトバウンド通信を可能にするインターネットゲートウェイ。
resource "aws_internet_gateway" "this" {
  # refs: https://registry.terraform.io/providers/hashicorp/aws/latest/docs/resources/internet_gateway

  # (Optional) The VPC ID to create in.
  vpc_id = aws_vpc.this.id

  # (Optional) A map of tags to assign to the resource.
  tags = {
    Name      = "${local.vpc.name}-igw"
    NameShort = "${var.vpc.name_short}-igw"
  }

  lifecycle {
    ignore_changes = [
      tags["CreatedAt"],
      tags["CreatedDate"]
    ]
  }
}

# [VPC (Virtual Private Cloud)]
# Provides an Elastic IP resource.
# NATゲートウェイに割り当てる固定IPアドレス。AZごとに1つ確保し高可用性を実現する。
resource "aws_eip" "nat" {
  # refs: https://registry.terraform.io/providers/hashicorp/aws/latest/docs/resources/eip
  count = var.vpc.public_subnet_count

  # (Optional) Indicates if this EIP is for use in VPC.
  domain = "vpc"

  # (Optional) A map of tags to assign to the resource.
  tags = {
    Name      = "${local.vpc.name}-nat-eip-${count.index}"
    NameShort = "${var.vpc.name_short}-nat-eip-${count.index}"
  }

  lifecycle {
    ignore_changes = [
      tags["CreatedAt"],
      tags["CreatedDate"]
    ]
  }
}

# [VPC (Virtual Private Cloud)]
# Provides a resource to create a VPC NAT Gateway.
# プライベートサブネットからインターネットへのアウトバウンド通信を中継するNATゲートウェイ。AZごとに配置し耐障害性を確保する。
resource "aws_nat_gateway" "this" {
  # refs: https://registry.terraform.io/providers/hashicorp/aws/latest/docs/resources/nat_gateway
  count = var.vpc.public_subnet_count

  # (Optional) The Allocation ID of the Elastic IP address for the NAT Gateway.
  allocation_id = aws_eip.nat[count.index].id

  # (Required) The Subnet ID of the subnet in which to place the NAT Gateway.
  subnet_id = aws_subnet.public[count.index].id

  # (Optional) The connectivity type for the NAT Gateway. Valid values are private and public. Defaults to public.
  connectivity_type = "public"

  # (Optional) A map of tags to assign to the resource.
  tags = {
    Name      = "${local.vpc.name}-nat-${local.public_subnets[count.index].az}"
    NameShort = "${var.vpc.name_short}-nat-${local.public_subnets[count.index].az}"
  }

  lifecycle {
    ignore_changes = [
      tags["CreatedAt"],
      tags["CreatedDate"]
    ]
  }

  depends_on = [aws_internet_gateway.this]
}

# [VPC (Virtual Private Cloud)]
# Provides a resource to create a VPC routing table for public subnets.
# パブリックサブネットのルーティングテーブル。全トラフィックをインターネットゲートウェイへルーティングする。
resource "aws_route_table" "public" {
  # refs: https://registry.terraform.io/providers/hashicorp/aws/latest/docs/resources/route_table

  # (Required) The VPC ID.
  vpc_id = aws_vpc.this.id

  route {
    cidr_block = "0.0.0.0/0"
    gateway_id = aws_internet_gateway.this.id
  }

  # (Optional) A map of tags to assign to the resource.
  tags = {
    Name      = "${local.vpc.name}-public-rt"
    NameShort = "${var.vpc.name_short}-public-rt"
  }

  lifecycle {
    ignore_changes = [
      tags["CreatedAt"],
      tags["CreatedDate"]
    ]
  }
}

# [VPC (Virtual Private Cloud)]
# Provides a resource to create an association between a route table and a subnet.
# パブリックサブネットとパブリックルートテーブルの関連付け。
resource "aws_route_table_association" "public" {
  # refs: https://registry.terraform.io/providers/hashicorp/aws/latest/docs/resources/route_table_association
  count = var.vpc.public_subnet_count

  # (Optional) The subnet ID to create an association.
  subnet_id = aws_subnet.public[count.index].id

  # (Required) The ID of the routing table to associate with.
  route_table_id = aws_route_table.public.id
}

# [VPC (Virtual Private Cloud)]
# Provides a resource to create a VPC routing table for private subnets.
# プライベートサブネットのルーティングテーブル。AZごとのNATゲートウェイ経由でインターネットへルーティングする。
resource "aws_route_table" "private" {
  # refs: https://registry.terraform.io/providers/hashicorp/aws/latest/docs/resources/route_table
  count = var.vpc.private_subnet_count

  # (Required) The VPC ID.
  vpc_id = aws_vpc.this.id

  route {
    cidr_block     = "0.0.0.0/0"
    nat_gateway_id = aws_nat_gateway.this[count.index].id
  }

  # (Optional) A map of tags to assign to the resource.
  tags = {
    Name      = "${local.vpc.name}-private-rt-${count.index}"
    NameShort = "${var.vpc.name_short}-private-rt-${count.index}"
  }

  lifecycle {
    ignore_changes = [
      tags["CreatedAt"],
      tags["CreatedDate"]
    ]
  }
}

# [VPC (Virtual Private Cloud)]
# Provides a resource to create an association between a route table and a subnet.
# プライベートサブネットとプライベートルートテーブルの関連付け。
resource "aws_route_table_association" "private" {
  # refs: https://registry.terraform.io/providers/hashicorp/aws/latest/docs/resources/route_table_association
  count = var.vpc.private_subnet_count

  # (Optional) The subnet ID to create an association.
  subnet_id = aws_subnet.private[count.index].id

  # (Required) The ID of the routing table to associate with.
  route_table_id = aws_route_table.private[count.index].id
}
