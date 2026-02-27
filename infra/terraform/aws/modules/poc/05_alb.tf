# [ELB (Elastic Load Balancing)]
# Provides a Load Balancer resource (Application Load Balancer).
# バックエンドAPIへのHTTPトラフィックを受け付けるALB。パブリックサブネットに配置しインターネットからアクセス可能にする。

locals {
  alb = {
    name = var.alb.use_name_short_for_resource_name ? var.alb.name_short : "${var.common.prefix}${var.alb.resource_prefix}${var.alb.name_short}${var.common.suffix}"
  }
  alb_tg = {
    name = var.alb.target_group.use_name_short_for_resource_name ? var.alb.target_group.name_short : "${var.common.prefix}${var.alb.target_group.resource_prefix}${var.alb.target_group.name_short}${var.common.suffix}"
  }
}

resource "aws_lb" "this" {
  # refs: https://registry.terraform.io/providers/hashicorp/aws/latest/docs/resources/lb

  # (Optional) The name of the LB. This name must be unique within your AWS account.
  name = local.alb.name

  # (Optional, Default: true) If true, the LB will be internal. Defaults to false.
  internal = var.alb.internal

  # (Optional) The type of load balancer to create. Possible values are application, gateway, or network.
  load_balancer_type = "application"

  # (Optional) A list of security group IDs to assign to the LB.
  security_groups = [aws_security_group.alb.id]

  # (Optional) A list of subnet IDs to attach to the LB.
  subnets = aws_subnet.public[*].id

  # (Optional) If true, deletion of the load balancer will be disabled via the AWS API.
  enable_deletion_protection = lookup(
    var.alb.deletion_protection,
    var.common.env == "prod" ? "prod" : "non-prod",
    false
  )

  # (Optional) If true, cross-zone load balancing of the load balancer will be enabled.
  enable_cross_zone_load_balancing = true

  # (Optional) Indicates whether HTTP/2 is enabled. Defaults to true.
  enable_http2 = true

  # (Optional) If true, the LB will drop invalid header fields. Defaults to false.
  drop_invalid_header_fields = true

  # (Optional) A map of tags to assign to the resource.
  tags = {
    Name      = local.alb.name
    NameShort = var.alb.name_short
  }

  lifecycle {
    ignore_changes = [
      tags["CreatedAt"],
      tags["CreatedDate"]
    ]
  }

  timeouts {
    create = var.alb.timeouts[var.common.env == "prod" ? "prod" : "non-prod"].create
    update = var.alb.timeouts[var.common.env == "prod" ? "prod" : "non-prod"].update
    delete = var.alb.timeouts[var.common.env == "prod" ? "prod" : "non-prod"].delete
  }
}

# [ELB (Elastic Load Balancing)]
# Provides a Target Group resource for use with Load Balancer resources.
# ALBからECSタスクへトラフィックを振り分けるターゲットグループ。IPモードでFargateタスクを直接ターゲットとする。
resource "aws_lb_target_group" "backend" {
  # refs: https://registry.terraform.io/providers/hashicorp/aws/latest/docs/resources/lb_target_group

  # (Optional, Forces new resource) Name of the target group.
  name = local.alb_tg.name

  # (May be required, Forces new resource) Port on which targets receive traffic, unless overridden when registering a specific target.
  port = var.ecs.backend.container_port

  # (May be required, Forces new resource) Protocol to use for routing traffic to the targets.
  protocol = "HTTP"

  # (Optional, Forces new resource) Identifier of the VPC in which to create the target group.
  vpc_id = aws_vpc.this.id

  # (Optional, Forces new resource) Type of target that you must specify when registering targets with this target group. Default is instance.
  target_type = "ip"

  health_check {
    # (Optional) Whether health checks are enabled. Defaults to true.
    enabled = true

    # (Optional) Number of consecutive health check successes required before considering a target healthy. Range 2-10.
    healthy_threshold = 2

    # (Optional) Number of consecutive health check failures required before considering a target unhealthy. Range 2-10.
    unhealthy_threshold = 3

    # (Optional) Amount of time, in seconds, during which no response from a target means a failed health check.
    timeout = 5

    # (Optional) Approximate amount of time, in seconds, between health checks of an individual target.
    interval = 30

    # (Optional) Destination for the health check request.
    path = "/api/health"

    # (Optional) Response codes to use when checking for a healthy responses from a target.
    matcher = "200"
  }

  # (Optional) A map of tags to assign to the resource.
  tags = {
    Name      = local.alb_tg.name
    NameShort = var.alb.target_group.name_short
  }

  lifecycle {
    ignore_changes = [
      tags["CreatedAt"],
      tags["CreatedDate"]
    ]
  }
}

# [ELB (Elastic Load Balancing)]
# Provides a Load Balancer Listener resource.
# ALBのHTTPリスナー。ポート80で受信したリクエストをバックエンドターゲットグループへ転送する。
resource "aws_lb_listener" "http" {
  # refs: https://registry.terraform.io/providers/hashicorp/aws/latest/docs/resources/lb_listener

  # (Required, Forces new resource) ARN of the load balancer.
  load_balancer_arn = aws_lb.this.arn

  # (Optional) Port on which the load balancer is listening. Not valid for Gateway Load Balancers.
  port = 80

  # (Optional) Protocol for connections from clients to the load balancer. For ALBs, valid values are HTTP and HTTPS.
  protocol = "HTTP"

  default_action {
    # (Required) Type of routing action. Valid values are forward, redirect, fixed-response, authenticate-cognito and authenticate-oidc.
    type = "forward"

    # (Optional) ARN of the Target Group to which to route traffic.
    target_group_arn = aws_lb_target_group.backend.arn
  }

  # (Optional) A map of tags to assign to the resource.
  tags = {
    Name      = "${local.alb.name}-http"
    NameShort = "${var.alb.name_short}-http"
  }

  lifecycle {
    ignore_changes = [
      tags["CreatedAt"],
      tags["CreatedDate"]
    ]
  }
}
