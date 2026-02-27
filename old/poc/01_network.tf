locals {
  vpc = merge(var.vpc, {
    name = var.vpc.use_name_short_for_resource_name ? var.vpc.name_short : "${var.common.prefix}${var.vpc.resource_prefix}${var.vpc.name_short}${var.common.suffix}"
  })

  public_subnets = [
    for idx in range(var.vpc.public_subnet_count) : {
      name_short = "public-${idx}"
      name       = "${var.common.prefix}subnet-public-${idx}${var.common.suffix}"
      cidr_block = cidrsubnet(var.vpc.cidr_block, 8, idx)
      az_index   = idx
    }
  ]

  private_subnets = [
    for idx in range(var.vpc.private_subnet_count) : {
      name_short = "private-${idx}"
      name       = "${var.common.prefix}subnet-private-${idx}${var.common.suffix}"
      cidr_block = cidrsubnet(var.vpc.cidr_block, 8, idx + 10)
      az_index   = idx
    }
  ]
}

# [VPC (Virtual Private Cloud)]
# Provides a VPC resource for isolated network infrastructure.
# アプリケーション用のVPCを作成する。パブリック・プライベートサブネット、NAT Gateway、ルートテーブルを含むネットワーク基盤を構築する。

resource "aws_vpc" "this" {
  # refs: https://registry.terraform.io/providers/hashicorp/aws/latest/docs/resources/vpc

  # (Optional) The IPv4 CIDR block for the VPC. CIDR can be explicitly set or it can be derived from IPAM using `ipv4_netmask_length`.
  cidr_block = local.vpc.cidr_block

  # (Optional) A boolean flag to enable/disable DNS hostnames in the VPC. Defaults to false.
  enable_dns_hostnames = local.vpc.enable_dns_hostnames

  # (Optional) A boolean flag to enable/disable DNS support in the VPC. Defaults to true.
  enable_dns_support = local.vpc.enable_dns_support

  # (Optional) A tenancy option for instances launched into the VPC. Default is `default`.
  instance_tenancy = "default"

  # (Optional) Requests an Amazon-provided IPv6 CIDR block with a /56 prefix length for the VPC.
  assign_generated_ipv6_cidr_block = false

  # (Optional) Indicates whether Network Address Usage metrics are enabled for your VPC. Defaults to false.
  enable_network_address_usage_metrics = false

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

# Provides a resource to create a VPC Internet Gateway for public internet access.
# VPCからインターネットへの通信を可能にするゲートウェイ。パブリックサブネットのリソースがインターネットにアクセスするために必要。
resource "aws_internet_gateway" "this" {
  # refs: https://registry.terraform.io/providers/hashicorp/aws/latest/docs/resources/internet_gateway

  # (Optional) The VPC ID to create in.
  vpc_id = aws_vpc.this.id

  # (Optional) A map of tags to assign to the resource.
  tags = {
    Name      = "${var.common.prefix}igw-${var.vpc.name_short}${var.common.suffix}"
    NameShort = "igw-${var.vpc.name_short}"
  }

  lifecycle {
    ignore_changes = [
      tags["CreatedAt"],
      tags["CreatedDate"]
    ]
  }
}

# Provides an VPC subnet resource for public-facing services.
# インターネットからアクセス可能なパブリックサブネット。ALBやNAT Gatewayを配置する。
resource "aws_subnet" "public" {
  # refs: https://registry.terraform.io/providers/hashicorp/aws/latest/docs/resources/subnet
  for_each = { for subnet in local.public_subnets : subnet.name_short => subnet }

  # (Optional) The VPC ID.
  vpc_id = aws_vpc.this.id

  # (Optional) The IPv4 CIDR block for the subnet.
  cidr_block = each.value.cidr_block

  # (Optional) The AZ for the subnet.
  availability_zone = data.aws_availability_zones.available.names[each.value.az_index]

  # (Optional) Specify true to indicate that instances launched into the subnet should be assigned a public IP address. Default is `false`.
  map_public_ip_on_launch = true

  # (Optional) A map of tags to assign to the resource.
  tags = {
    Name      = each.value.name
    NameShort = each.value.name_short
  }

  lifecycle {
    ignore_changes = [
      tags["CreatedAt"],
      tags["CreatedDate"]
    ]
  }
}

# Provides an VPC subnet resource for internal backend services.
# インターネットから直接アクセスできないプライベートサブネット。ECSタスク等のバックエンドサービスを配置する。
resource "aws_subnet" "private" {
  # refs: https://registry.terraform.io/providers/hashicorp/aws/latest/docs/resources/subnet
  for_each = { for subnet in local.private_subnets : subnet.name_short => subnet }

  # (Optional) The VPC ID.
  vpc_id = aws_vpc.this.id

  # (Optional) The IPv4 CIDR block for the subnet.
  cidr_block = each.value.cidr_block

  # (Optional) The AZ for the subnet.
  availability_zone = data.aws_availability_zones.available.names[each.value.az_index]

  # (Optional) Specify true to indicate that instances launched into the subnet should be assigned a public IP address. Default is `false`.
  map_public_ip_on_launch = false

  # (Optional) A map of tags to assign to the resource.
  tags = {
    Name      = each.value.name
    NameShort = each.value.name_short
  }

  lifecycle {
    ignore_changes = [
      tags["CreatedAt"],
      tags["CreatedDate"]
    ]
  }
}

# [EC2 (Elastic Compute Cloud)]
# Provides an Elastic IP resource for the NAT Gateway.
# NAT Gatewayに割り当てる固定IPアドレス。プライベートサブネットからの外向き通信の送信元IPとなる。

resource "aws_eip" "nat" {
  # refs: https://registry.terraform.io/providers/hashicorp/aws/latest/docs/resources/eip

  # (Optional) Boolean if the EIP is in a VPC or not. Defaults to true.
  domain = "vpc"

  # (Optional) A map of tags to assign to the resource.
  tags = {
    Name      = "${var.common.prefix}eip-nat${var.common.suffix}"
    NameShort = "eip-nat"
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
# Provides a resource to create a VPC NAT Gateway for private subnet egress.
# プライベートサブネットからインターネットへの外向き通信を可能にするNAT Gateway。イメージのプル等に必要。

resource "aws_nat_gateway" "this" {
  # refs: https://registry.terraform.io/providers/hashicorp/aws/latest/docs/resources/nat_gateway

  # (Required) The Allocation ID of the Elastic IP address for the NAT Gateway.
  allocation_id = aws_eip.nat.id

  # (Required) The Subnet ID of the subnet in which to place the NAT Gateway.
  subnet_id = aws_subnet.public["public-0"].id

  # (Optional) A map of tags to assign to the resource.
  tags = {
    Name      = "${var.common.prefix}nat-${var.vpc.name_short}${var.common.suffix}"
    NameShort = "nat-${var.vpc.name_short}"
  }

  lifecycle {
    ignore_changes = [
      tags["CreatedAt"],
      tags["CreatedDate"]
    ]
  }

  depends_on = [aws_internet_gateway.this]
}

# Provides a resource to create a VPC routing table for public subnets.
# パブリックサブネット用のルートテーブル。Internet Gateway経由でインターネットへルーティングする。
resource "aws_route_table" "public" {
  # refs: https://registry.terraform.io/providers/hashicorp/aws/latest/docs/resources/route_table

  # (Required) The VPC ID.
  vpc_id = aws_vpc.this.id

  # (Optional) A list of route objects.
  route {
    cidr_block = "0.0.0.0/0"
    gateway_id = aws_internet_gateway.this.id
  }

  # (Optional) A map of tags to assign to the resource.
  tags = {
    Name      = "${var.common.prefix}rt-public${var.common.suffix}"
    NameShort = "rt-public"
  }

  lifecycle {
    ignore_changes = [
      tags["CreatedAt"],
      tags["CreatedDate"]
    ]
  }
}

# Provides a resource to create a VPC routing table for private subnets.
# プライベートサブネット用のルートテーブル。NAT Gateway経由でインターネットへルーティングする。
resource "aws_route_table" "private" {
  # refs: https://registry.terraform.io/providers/hashicorp/aws/latest/docs/resources/route_table

  # (Required) The VPC ID.
  vpc_id = aws_vpc.this.id

  # (Optional) A list of route objects.
  route {
    cidr_block     = "0.0.0.0/0"
    nat_gateway_id = aws_nat_gateway.this.id
  }

  # (Optional) A map of tags to assign to the resource.
  tags = {
    Name      = "${var.common.prefix}rt-private${var.common.suffix}"
    NameShort = "rt-private"
  }

  lifecycle {
    ignore_changes = [
      tags["CreatedAt"],
      tags["CreatedDate"]
    ]
  }
}

# Provides a resource to create an association between a route table and a public subnet.
# パブリックサブネットとルートテーブルを関連付ける。
resource "aws_route_table_association" "public" {
  # refs: https://registry.terraform.io/providers/hashicorp/aws/latest/docs/resources/route_table_association
  for_each = aws_subnet.public

  # (Optional) The subnet ID to create an association.
  subnet_id = each.value.id

  # (Required) The ID of the routing table to associate with.
  route_table_id = aws_route_table.public.id
}

# Provides a resource to create an association between a route table and a private subnet.
# プライベートサブネットとルートテーブルを関連付ける。
resource "aws_route_table_association" "private" {
  # refs: https://registry.terraform.io/providers/hashicorp/aws/latest/docs/resources/route_table_association
  for_each = aws_subnet.private

  # (Optional) The subnet ID to create an association.
  subnet_id = each.value.id

  # (Required) The ID of the routing table to associate with.
  route_table_id = aws_route_table.private.id
}

# TODO: VPC flow log
