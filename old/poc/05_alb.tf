locals {
  alb = merge(var.alb, {
    name = var.alb.use_name_short_for_resource_name ? var.alb.name_short : "${var.common.prefix}${var.alb.resource_prefix}${var.alb.name_short}${var.common.suffix}"
  })
  alb_tg = merge(var.alb.target_group, {
    name = var.alb.target_group.use_name_short_for_resource_name ? var.alb.target_group.name_short : "${var.common.prefix}${var.alb.target_group.resource_prefix}${var.alb.target_group.name_short}${var.common.suffix}"
  })
}

# [ELB (Elastic Load Balancing)]
# Provides an Application Load Balancer resource for distributing HTTP/HTTPS traffic.
# フロントエンドとバックエンドAPIへのトラフィックを分散するALB。パブリックサブネットに配置しCloudFront経由でアクセスされる。

resource "aws_lb" "this" {
  # refs: https://registry.terraform.io/providers/hashicorp/aws/latest/docs/resources/lb

  # (Optional) Name of the load balancer. Must be unique within your AWS account, max 32 characters.
  name = local.alb.name

  # (Optional) Type of load balancer to create. Possible values: application, gateway, or network. Default is application.
  load_balancer_type = "application"

  # (Optional) If true, the load balancer will be internal and not exposed to the internet.
  internal = var.alb.internal

  # (Optional) If true, prevents the load balancer from being deleted via the AWS API. Defaults to false.
  enable_deletion_protection = lookup(var.alb.deletion_protection, var.common.env == "prod" ? "prod" : "non-prod", false)

  # (Optional) Whether HTTP/2 is enabled for the load balancer. Defaults to true.
  enable_http2 = true

  # (Optional) Controls how the load balancer handles HTTP desync. Valid values: monitor, defensive (default), strictest.
  desync_mitigation_mode = "defensive"

  # (Optional) Whether HTTP headers with invalid header fields are removed by the load balancer (true) or routed to targets (false).
  drop_invalid_header_fields = true

  # (Optional) Type of IP addresses used by the subnets. Valid values: ipv4, dualstack.
  ip_address_type = "ipv4"

  # Security groups to assign to the load balancer.
  security_groups = [aws_security_group.alb.id]

  # List of subnet IDs to attach to the LB - must be in at least two different AZs.
  subnets = [for subnet in aws_subnet.public : subnet.id]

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
}

# Provides a Target Group resource for the backend ECS service.
# バックエンドECSサービスのターゲットグループ。ヘルスチェックでコンテナの健全性を監視する。
resource "aws_lb_target_group" "backend" {
  # refs: https://registry.terraform.io/providers/hashicorp/aws/latest/docs/resources/lb_target_group

  # (Optional) Name of the target group. Max 32 characters.
  name = local.alb_tg.name

  # (Optional) Port on which targets receive traffic. Required when target_type is instance, ip, or alb.
  port = var.ecs.backend.container_port

  # (Optional) Protocol used for routing traffic to targets. Valid values: HTTP, HTTPS, TCP, etc.
  protocol = "HTTP"

  # (Optional) Protocol version. Specify HTTP1 (default) for HTTP/1.1 targets.
  protocol_version = "HTTP1"

  # (Optional) Type of target to register. Valid values: instance, ip, lambda, or alb. Default is instance.
  target_type = "ip"

  # (Optional) ID of the VPC where targets are located.
  vpc_id = aws_vpc.this.id

  # (Optional) Amount of time (in seconds) for deregistration delay. Default is 300 seconds.
  deregistration_delay = 30

  # Health check configuration.
  health_check {
    # (Optional) Whether health checks are enabled. Defaults to true.
    enabled = true

    # (Optional) Number of consecutive successful health checks required. Range: 2-10, default: 3.
    healthy_threshold = 3

    # (Optional) Approximate interval between health checks in seconds. Range: 5-300, default: 30.
    interval = 30

    # (Optional) Response codes that indicate a successful health check. For HTTP/HTTPS: "200,202" or "200-299".
    matcher = "200"

    # (Optional) Destination path for health check requests.
    path = "/api/health"

    # (Optional) Port used for health checks.
    port = "traffic-port"

    # (Optional) Protocol used for health check requests.
    protocol = "HTTP"

    # (Optional) Time in seconds to wait for a response. Range: 2-120 seconds.
    timeout = 5

    # (Optional) Number of consecutive failed health checks required. Range: 2-10, default: 3.
    unhealthy_threshold = 3
  }

  # (Optional) A map of tags to assign to the resource.
  tags = {
    Name      = local.alb_tg.name
    NameShort = var.alb.target_group.name_short
  }

  lifecycle {
    create_before_destroy = true
    ignore_changes = [
      tags["CreatedAt"],
      tags["CreatedDate"]
    ]
  }
}

# Provides an ALB Listener resource for HTTP to HTTPS redirect.
# HTTPリクエストをHTTPSにリダイレクトするリスナー。全通信をTLS暗号化する。
resource "aws_lb_listener" "http" {
  # refs: https://registry.terraform.io/providers/hashicorp/aws/latest/docs/resources/lb_listener

  # (Required) ARN of the load balancer.
  load_balancer_arn = aws_lb.this.arn

  # (Optional) Port on which the load balancer is listening. Typically 80 for HTTP.
  port = 80

  # (Optional) Protocol for connections from clients to the load balancer. Valid values: HTTP, HTTPS.
  protocol = "HTTP"

  # Default action: redirect HTTP to HTTPS.
  default_action {
    # (Required) Type of routing action. Valid values: forward, redirect, fixed-response, etc.
    type = "redirect"

    redirect {
      # (Optional) Port for redirect.
      port = "443"

      # (Optional) Protocol for redirect.
      protocol = "HTTPS"

      # (Required) HTTP status code for redirect. HTTP_301 (permanent) or HTTP_302 (temporary).
      status_code = "HTTP_301"
    }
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

# Provides an ALB Listener resource for HTTPS traffic forwarding.
# HTTPSリクエストをバックエンドターゲットグループに転送するリスナー。TLS 1.3対応のセキュリティポリシーを使用。
resource "aws_lb_listener" "https" {
  # refs: https://registry.terraform.io/providers/hashicorp/aws/latest/docs/resources/lb_listener

  # (Required) ARN of the load balancer.
  load_balancer_arn = aws_lb.this.arn

  # (Optional) Port on which the load balancer is listening. Typically 443 for HTTPS.
  port = 443

  # (Optional) Protocol for connections from clients to the load balancer.
  protocol = "HTTPS"

  # (Optional) SSL security policy. Determines which ciphers and protocols are supported.
  ssl_policy = "ELBSecurityPolicy-TLS13-1-2-2021-06"

  # (Optional) ARN of the SSL server certificate to use.
  # Reference the validated certificate ARN to ensure proper dependency chain:
  # destroy order: listener -> validation -> certificate (prevents "certificate in use" errors)
  certificate_arn = aws_acm_certificate_validation.alb.certificate_arn

  # Default action: forward to backend target group.
  default_action {
    # (Required) Type of routing action.
    type = "forward"

    # (Optional) Target group ARN. Required when type is forward.
    target_group_arn = aws_lb_target_group.backend.arn
  }

  # (Optional) A map of tags to assign to the resource.
  tags = {
    Name      = "${local.alb.name}-https"
    NameShort = "${var.alb.name_short}-https"
  }

  lifecycle {
    ignore_changes = [
      tags["CreatedAt"],
      tags["CreatedDate"]
    ]
  }
}

# [ACM (AWS Certificate Manager)]
# Provides an ACM certificate resource for ALB HTTPS termination in the primary region.
# ALBで使用するSSL/TLS証明書。ALBは同一リージョンの証明書が必要なためプライマリリージョンで発行する。

resource "aws_acm_certificate" "alb" {
  # refs: https://registry.terraform.io/providers/hashicorp/aws/latest/docs/resources/acm_certificate
  # ALB requires certificate in the same region

  # (Required) Domain name for which the certificate should be issued.
  domain_name = var.domain_name

  # (Optional) Additional domain names covered by this certificate (SANs).
  subject_alternative_names = ["*.${var.domain_name}"]

  # (Required) Method to validate domain ownership. DNS or EMAIL.
  validation_method = "DNS"

  lifecycle {
    create_before_destroy = true
    ignore_changes = [
      tags["CreatedAt"],
      tags["CreatedDate"]
    ]
  }

  # (Optional) A map of tags to assign to the resource.
  tags = {
    Name      = "${var.common.prefix}acm-alb-${var.acm.name_short}${var.common.suffix}"
    NameShort = "acm-alb-${var.acm.name_short}"
  }
}

# Provides a Route 53 record for ALB certificate DNS validation.
# ALB用ACM証明書のドメイン検証DNSレコード。
resource "aws_route53_record" "alb_cert_validation" {
  # refs: https://registry.terraform.io/providers/hashicorp/aws/latest/docs/resources/route53_record
  for_each = {
    for dvo in aws_acm_certificate.alb.domain_validation_options : dvo.domain_name => {
      name   = dvo.resource_record_name
      record = dvo.resource_record_value
      type   = dvo.resource_record_type
    }
  }

  allow_overwrite = true
  name            = each.value.name
  records         = [each.value.record]
  ttl             = 60
  type            = each.value.type
  zone_id         = aws_route53_zone.this.zone_id
}

# Represents a successful validation of the ALB ACM certificate.
# ALB用ACM証明書のDNS検証完了を待機するリソース。
resource "aws_acm_certificate_validation" "alb" {
  # refs: https://registry.terraform.io/providers/hashicorp/aws/latest/docs/resources/acm_certificate_validation

  # (Required) ARN of the certificate to validate.
  certificate_arn = aws_acm_certificate.alb.arn

  # (Optional) List of FQDNs for the validation records.
  validation_record_fqdns = [for record in aws_route53_record.alb_cert_validation : record.fqdn]

  timeouts {
    create = var.acm.timeouts[var.common.env == "prod" ? "prod" : "non-prod"].create
  }
}
