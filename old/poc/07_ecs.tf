locals {
  ecs = merge(var.ecs, {
    cluster_name = var.ecs.use_name_short_for_resource_name ? var.ecs.cluster_name_short : "${var.common.prefix}${var.ecs.resource_prefix}${var.ecs.cluster_name_short}${var.common.suffix}"
    backend = merge(var.ecs.backend, {
      service_name        = var.ecs.backend.use_name_short_for_resource_name ? var.ecs.backend.name_short : "${var.common.prefix}ecs-svc-${var.ecs.backend.name_short}${var.common.suffix}"
      task_family         = var.ecs.backend.use_name_short_for_resource_name ? var.ecs.backend.name_short : "${var.common.prefix}ecs-task-${var.ecs.backend.name_short}${var.common.suffix}"
      log_group_name      = var.ecs.backend.use_name_short_for_resource_name ? "/ecs/${var.ecs.backend.name_short}" : "/ecs/${var.common.prefix}${var.ecs.backend.name_short}${var.common.suffix}"
      execution_role_name = var.ecs.backend.use_name_short_for_resource_name ? var.ecs.backend.name_short : "${var.common.prefix}iam-role-ecs-exec-${var.ecs.backend.name_short}${var.common.suffix}"
      task_role_name      = var.ecs.backend.use_name_short_for_resource_name ? var.ecs.backend.name_short : "${var.common.prefix}iam-role-ecs-task-${var.ecs.backend.name_short}${var.common.suffix}"
    })
  })
}

# [CloudWatch Logs]
# Provides a CloudWatch Log Group resource for ECS container logs.
# ECSコンテナのアプリケーションログを収集・保持するロググループ。

resource "aws_cloudwatch_log_group" "backend" {
  # refs: https://registry.terraform.io/providers/hashicorp/aws/latest/docs/resources/cloudwatch_log_group

  # (Optional, Forces new resource) The name of the log group.
  name = local.ecs.backend.log_group_name

  # (Optional) Specifies the number of days you want to retain log events. Default is 0 (never expire).
  retention_in_days = var.ecs.backend.log_retention_days

  # (Optional) A map of tags to assign to the resource.
  tags = {
    Name      = local.ecs.backend.log_group_name
    NameShort = "logs-${var.ecs.backend.name_short}"
  }

  lifecycle {
    ignore_changes = [
      tags["CreatedAt"],
      tags["CreatedDate"]
    ]
  }
}

# [ECS (Elastic Container Service)]
# Provides an ECS cluster resource for running containerized services.
# コンテナ化されたサービスを実行するECSクラスター。Container Insightsでメトリクスを収集。

resource "aws_ecs_cluster" "this" {
  # refs: https://registry.terraform.io/providers/hashicorp/aws/latest/docs/resources/ecs_cluster

  # (Required) Name of the cluster (up to 255 letters, numbers, hyphens, and underscores).
  name = local.ecs.cluster_name

  # (Optional) Configuration block for setting cluster settings.
  setting {
    # (Required) Name of the setting to manage. Valid values: containerInsights.
    name = "containerInsights"

    # (Required) Value to assign to the cluster setting. Valid values: enabled, disabled.
    value = var.ecs.container_insights ? "enabled" : "disabled"
  }

  # (Optional) A map of tags to assign to the resource.
  tags = {
    Name      = local.ecs.cluster_name
    NameShort = var.ecs.cluster_name_short
  }

  lifecycle {
    ignore_changes = [
      tags["CreatedAt"],
      tags["CreatedDate"]
    ]
  }
}

# [IAM (Identity & Access Management)]
# Provides an IAM role for ECS task execution (image pull and log writing).
# ECSタスク実行用のIAMロール。ECRからのイメージプルとCloudWatch Logsへのログ書き込みを許可する。

resource "aws_iam_role" "ecs_execution" {
  # refs: https://registry.terraform.io/providers/hashicorp/aws/latest/docs/resources/iam_role

  # (Optional, Forces new resource) Friendly name of the role.
  name = local.ecs.backend.execution_role_name

  # (Required) Policy that grants an entity permission to assume the role.
  assume_role_policy = jsonencode({
    Version = "2012-10-17"
    Statement = [
      {
        Effect = "Allow"
        Principal = {
          Service = "ecs-tasks.amazonaws.com"
        }
        Action = "sts:AssumeRole"
      }
    ]
  })

  # (Optional) Description of the role.
  description = "ECS task execution role for pulling images and writing logs"

  # (Optional) A map of tags to assign to the role.
  tags = {
    Name      = local.ecs.backend.execution_role_name
    NameShort = "iam-role-ecs-exec-${var.ecs.backend.name_short}"
  }

  lifecycle {
    ignore_changes = [
      tags["CreatedAt"],
      tags["CreatedDate"]
    ]
  }
}

# Attaches the AmazonECSTaskExecutionRolePolicy to the ECS execution role.
# ECSタスク実行ロールにAWS管理ポリシーをアタッチする。
resource "aws_iam_role_policy_attachment" "ecs_execution" {
  # refs: https://registry.terraform.io/providers/hashicorp/aws/latest/docs/resources/iam_role_policy_attachment

  # (Required) The name of the IAM role to which the policy should be applied.
  role = aws_iam_role.ecs_execution.name

  # (Required) The ARN of the policy you want to apply.
  policy_arn = "arn:aws:iam::aws:policy/service-role/AmazonECSTaskExecutionRolePolicy"
}

# Provides an IAM role for ECS task application permissions.
# ECSタスクがアプリケーションとしてAWSサービスにアクセスするためのIAMロール。
resource "aws_iam_role" "ecs_task" {
  # refs: https://registry.terraform.io/providers/hashicorp/aws/latest/docs/resources/iam_role

  # (Optional, Forces new resource) Friendly name of the role.
  name = local.ecs.backend.task_role_name

  # (Required) Policy that grants an entity permission to assume the role.
  assume_role_policy = jsonencode({
    Version = "2012-10-17"
    Statement = [
      {
        Effect = "Allow"
        Principal = {
          Service = "ecs-tasks.amazonaws.com"
        }
        Action = "sts:AssumeRole"
      }
    ]
  })

  # (Optional) Description of the role.
  description = "ECS task role for the backend application"

  # (Optional) A map of tags to assign to the role.
  tags = {
    Name      = local.ecs.backend.task_role_name
    NameShort = "iam-role-ecs-task-${var.ecs.backend.name_short}"
  }

  lifecycle {
    ignore_changes = [
      tags["CreatedAt"],
      tags["CreatedDate"]
    ]
  }
}

# [ECS (Elastic Container Service)]
# Provides an ECS task definition resource for the Fargate backend service.
# Fargateで実行するバックエンドサービスのタスク定義。CPU・メモリ・コンテナ設定・ログ設定を管理する。

resource "aws_ecs_task_definition" "backend" {
  # refs: https://registry.terraform.io/providers/hashicorp/aws/latest/docs/resources/ecs_task_definition

  # (Required) A unique name for your task definition.
  family = local.ecs.backend.task_family

  # (Optional) Set of launch types required by the task. Valid values: EC2, FARGATE, EXTERNAL.
  requires_compatibilities = ["FARGATE"]

  # (Optional) Docker networking mode. Valid values: none, bridge, awsvpc, host. For Fargate, must be awsvpc.
  network_mode = "awsvpc"

  # (Optional) Number of CPU units used by the task. Required for Fargate.
  cpu = var.ecs.backend.cpu

  # (Optional) Amount (in MiB) of memory used by the task. Required for Fargate.
  memory = var.ecs.backend.memory

  # (Optional) ARN of IAM role that allows your Amazon ECS container agent to make calls to the ECS API.
  execution_role_arn = aws_iam_role.ecs_execution.arn

  # (Optional) ARN of IAM role that allows your Amazon ECS container task to make calls to other AWS services.
  task_role_arn = aws_iam_role.ecs_task.arn

  # (Required) A list of valid container definitions provided as a single valid JSON document.
  container_definitions = jsonencode([
    {
      name      = var.ecs.backend.name_short
      image     = "${aws_ecr_repository.backend.repository_url}:latest"
      essential = true

      portMappings = [
        {
          containerPort = var.ecs.backend.container_port
          hostPort      = var.ecs.backend.container_port
          protocol      = "tcp"
        }
      ]

      logConfiguration = {
        logDriver = "awslogs"
        options = {
          "awslogs-group"         = aws_cloudwatch_log_group.backend.name
          "awslogs-region"        = var.common.aws.region
          "awslogs-stream-prefix" = "ecs"
        }
      }

      healthCheck = {
        command     = ["CMD-SHELL", "wget --no-verbose --tries=1 --spider http://localhost:${var.ecs.backend.container_port}/api/health || exit 1"]
        interval    = 30
        timeout     = 5
        retries     = 3
        startPeriod = 10
      }
    }
  ])

  # (Optional) Configuration block for runtime_platform.
  runtime_platform {
    # (Optional) Must be set to either X86_64 or ARM64.
    cpu_architecture = "X86_64"

    # (Optional) If the requires_compatibilities is FARGATE this field is required; must be set to LINUX or WINDOWS_SERVER_2019_FULL or WINDOWS_SERVER_2019_CORE or WINDOWS_SERVER_2022_FULL or WINDOWS_SERVER_2022_CORE.
    operating_system_family = "LINUX"
  }

  # (Optional) A map of tags to assign to the resource.
  tags = {
    Name      = local.ecs.backend.task_family
    NameShort = "ecs-task-${var.ecs.backend.name_short}"
  }

  lifecycle {
    ignore_changes = [
      tags["CreatedAt"],
      tags["CreatedDate"]
    ]
  }
}

# Provides an ECS service resource for maintaining desired task count with load balancing.
# タスクの起動数維持とALBとの連携を管理するECSサービス。デプロイメントサーキットブレーカーで障害時の自動ロールバックに対応。
resource "aws_ecs_service" "backend" {
  # refs: https://registry.terraform.io/providers/hashicorp/aws/latest/docs/resources/ecs_service

  # (Required) Name of the service.
  name = local.ecs.backend.service_name

  # (Required) ARN of an ECS cluster.
  cluster = aws_ecs_cluster.this.id

  # (Required) Family and revision or full ARN of the task definition.
  task_definition = aws_ecs_task_definition.backend.arn

  # (Optional) Number of instances of the task definition to place and keep running.
  desired_count = var.ecs.backend.desired_count

  # (Optional) Launch type on which to run your service. Valid values: EC2, FARGATE, EXTERNAL.
  launch_type = "FARGATE"

  # (Optional) Scheduling strategy to use for the service. Valid values: REPLICA (default), DAEMON.
  scheduling_strategy = "REPLICA"

  # (Optional) Whether to enable Amazon ECS managed tags for the tasks within the service.
  enable_ecs_managed_tags = true

  # (Optional) Whether to enable the deployment circuit breaker logic for the service.
  deployment_circuit_breaker {
    # (Required) Whether to enable the deployment circuit breaker logic.
    enable = true

    # (Required) Whether to enable Amazon ECS to roll back the service if a service deployment fails.
    rollback = true
  }

  # (Optional) Configuration block for load balancers.
  load_balancer {
    # (Required) ARN of the Load Balancer target group to associate with the service.
    target_group_arn = aws_lb_target_group.backend.arn

    # (Required) Name of the container to associate with the load balancer.
    container_name = var.ecs.backend.name_short

    # (Required) Port on the container to associate with the load balancer.
    container_port = var.ecs.backend.container_port
  }

  # (Optional) Configuration block for VPC networking. Required for awsvpc network mode.
  network_configuration {
    # (Required) Subnets associated with the task or service.
    subnets = [for subnet in aws_subnet.private : subnet.id]

    # (Optional) Security groups associated with the task or service.
    security_groups = [aws_security_group.ecs.id]

    # (Optional) Whether to assign a public IP address to the ENI. Default is false.
    assign_public_ip = false
  }

  # (Optional) A map of tags to assign to the resource.
  tags = {
    Name      = local.ecs.backend.service_name
    NameShort = "ecs-svc-${var.ecs.backend.name_short}"
  }

  lifecycle {
    ignore_changes = [
      tags["CreatedAt"],
      tags["CreatedDate"],
      desired_count,
      task_definition
    ]
  }

  depends_on = [
    aws_lb_listener.https,
    aws_iam_role_policy_attachment.ecs_execution
  ]
}

# ============================================================================
# The following resources are commented out as there is no current use case.
# Uncomment and add corresponding variables as needed.
# 以下のリソースは現時点でユースケースがないためコメントアウト。
# 必要に応じてコメントを外し、対応するvariableを追加して使用してください。
# ============================================================================

# [ECS (Elastic Container Service)]
# Provides an ECS capacity provider resource for managing Auto Scaling integration.
# ECSクラスターのキャパシティプロバイダーを管理する。Fargateスポットインスタンスの活用でコスト最適化が可能。
# refs: https://registry.terraform.io/providers/hashicorp/aws/latest/docs/resources/ecs_capacity_provider
# Purpose: Configure Fargate Spot capacity providers to reduce costs for fault-tolerant workloads.
# 用途: 障害耐性のあるワークロードでFargate Spotを使用し、コストを削減する場合に使用する。
# Commented out: POC environment uses standard Fargate only; Spot instances are considered for production cost optimization.
# コメントアウト理由: POC環境では標準Fargateのみ使用。本番環境でのコスト最適化検討時にコメントを外す。
#
# resource "aws_ecs_capacity_provider" "fargate_spot" {
#   # refs: https://registry.terraform.io/providers/hashicorp/aws/latest/docs/resources/ecs_capacity_provider
#
#   # (Required) Name of the capacity provider.
#   name = "${local.ecs.cluster_name}-fargate-spot"
#
#   auto_scaling_group_provider {
#     # (Required) ARN of the associated auto scaling group.
#     auto_scaling_group_arn = var.ecs.auto_scaling_group_arn
#   }
# }

# [Application Auto Scaling]
# Provides an Application Auto Scaling target and policy for ECS service auto scaling.
# ECSサービスのオートスケーリングを設定する。CPU/メモリ使用率に基づいてタスク数を自動調整する。
# refs: https://registry.terraform.io/providers/hashicorp/aws/latest/docs/resources/appautoscaling_target
# Purpose: Automatically scale ECS tasks based on CPU/memory utilization or custom CloudWatch metrics.
# 用途: 負荷に応じてECSタスク数を自動スケーリングし、パフォーマンスとコストのバランスを取る場合に使用する。
# Commented out: POC uses a fixed desired_count; auto scaling will be configured for production workloads.
# コメントアウト理由: POC環境では固定のdesired_countを使用。本番ワークロードでのスケーリング設定時にコメントを外す。
#
# resource "aws_appautoscaling_target" "ecs" {
#   # refs: https://registry.terraform.io/providers/hashicorp/aws/latest/docs/resources/appautoscaling_target
#
#   # (Required) Max capacity of the scalable target.
#   max_capacity = 10
#
#   # (Required) Min capacity of the scalable target.
#   min_capacity = 1
#
#   # (Required) Resource type and unique identifier string for the resource associated with the scaling policy.
#   resource_id = "service/${aws_ecs_cluster.this.name}/${aws_ecs_service.backend.name}"
#
#   # (Required) Scalable dimension of the scalable target.
#   scalable_dimension = "ecs:service:DesiredCount"
#
#   # (Required) AWS service namespace of the scalable target.
#   service_namespace = "ecs"
# }
#
# resource "aws_appautoscaling_policy" "ecs_cpu" {
#   # refs: https://registry.terraform.io/providers/hashicorp/aws/latest/docs/resources/appautoscaling_policy
#
#   # (Required) Name of the policy.
#   name = "${local.ecs.backend.service_name}-cpu-scaling"
#
#   # (Required) Policy type. Valid values: StepScaling, TargetTrackingScaling.
#   policy_type = "TargetTrackingScaling"
#
#   # (Required) Resource type and unique identifier string.
#   resource_id        = aws_appautoscaling_target.ecs.resource_id
#   scalable_dimension = aws_appautoscaling_target.ecs.scalable_dimension
#   service_namespace  = aws_appautoscaling_target.ecs.service_namespace
#
#   target_tracking_scaling_policy_configuration {
#     # (Required) Target value for the metric.
#     target_value = 70.0
#
#     predefined_metric_specification {
#       # (Required) Metric type.
#       predefined_metric_type = "ECSServiceAverageCPUUtilization"
#     }
#   }
# }
