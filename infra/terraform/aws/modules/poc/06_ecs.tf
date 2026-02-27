# [ECS (Elastic Container Service)]
# Provides an ECS cluster, task definition, and service for the backend API.
# バックエンドAPIを実行するECSクラスター、タスク定義、サービスを管理する。Fargateで実行しインフラ管理の負荷を軽減する。

locals {
  ecs_cluster = {
    name = var.ecs.use_name_short_for_resource_name ? var.ecs.cluster_name_short : "${var.common.prefix}${var.ecs.resource_prefix}${var.ecs.cluster_name_short}${var.common.suffix}"
  }
  ecs_backend = {
    name = "${var.common.prefix}${var.ecs.resource_prefix}${var.ecs.backend.name_short}${var.common.suffix}"
  }
}

resource "aws_ecs_cluster" "this" {
  # refs: https://registry.terraform.io/providers/hashicorp/aws/latest/docs/resources/ecs_cluster

  # (Required) Name of the cluster (up to 255 letters, numbers, hyphens, and underscores).
  name = local.ecs_cluster.name

  setting {
    # (Required) Name of the setting to manage. Valid values: containerInsights.
    name = "containerInsights"

    # (Required) Value to assign to the setting.
    # Enable Container Insights for monitoring ECS cluster metrics and logs.
    # Container Insightsを有効化しECSクラスターのメトリクスとログの監視を可能にする。
    value = var.ecs.container_insights ? "enabled" : "disabled"
  }

  # (Optional) A map of tags to assign to the resource.
  tags = {
    Name      = local.ecs_cluster.name
    NameShort = var.ecs.cluster_name_short
  }

  lifecycle {
    ignore_changes = [
      tags["CreatedAt"],
      tags["CreatedDate"]
    ]
  }
}

# [CloudWatch]
# Provides a CloudWatch Log Group resource for backend ECS tasks.
# バックエンドECSタスクのコンテナログを集約するCloudWatch Logsロググループ。
resource "aws_cloudwatch_log_group" "backend" {
  # refs: https://registry.terraform.io/providers/hashicorp/aws/latest/docs/resources/cloudwatch_log_group

  # (Optional, Forces new resource) The name of the log group.
  name = "/ecs/${local.ecs_backend.name}"

  # (Optional) Specifies the number of days you want to retain log events in the specified log group.
  retention_in_days = var.ecs.backend.log_retention_days

  # (Optional) A map of tags to assign to the resource.
  tags = {
    Name      = "/ecs/${local.ecs_backend.name}"
    NameShort = var.ecs.backend.name_short
  }

  lifecycle {
    ignore_changes = [
      tags["CreatedAt"],
      tags["CreatedDate"]
    ]
  }
}

# [ECS (Elastic Container Service)]
# Manages a revision of an ECS task definition.
# バックエンドAPIコンテナの実行仕様を定義するタスク定義。CPU/メモリ割り当て、コンテナイメージ、ログ設定を管理する。
resource "aws_ecs_task_definition" "backend" {
  # refs: https://registry.terraform.io/providers/hashicorp/aws/latest/docs/resources/ecs_task_definition

  # (Required) A unique name for your task definition.
  family = local.ecs_backend.name

  # (Optional) Docker networking mode to use for the containers in the task. Valid values are none, bridge, awsvpc, and host.
  network_mode = "awsvpc"

  # (Optional) Set of launch types required by the task. Valid values are EC2 and FARGATE.
  requires_compatibilities = ["FARGATE"]

  # (Optional) Number of cpu units used by the task. Required for FARGATE launch type.
  cpu = var.ecs.backend.cpu

  # (Optional) Amount (in MiB) of memory used by the task. Required for FARGATE launch type.
  memory = var.ecs.backend.memory

  # (Optional) ARN of the task execution role that the Amazon ECS container agent and the Docker daemon can assume.
  execution_role_arn = aws_iam_role.ecs_execution.arn

  # (Optional) ARN of IAM role that allows your Amazon ECS container task to make calls to other AWS services.
  task_role_arn = aws_iam_role.ecs_task.arn

  # (Required) A list of valid container definitions provided as a single valid JSON document.
  container_definitions = jsonencode([
    {
      name      = "backend"
      image     = "${aws_ecr_repository.backend.repository_url}:latest"
      essential = true
      portMappings = [
        {
          containerPort = var.ecs.backend.container_port
          protocol      = "tcp"
        }
      ]
      environment = []
      logConfiguration = {
        logDriver = "awslogs"
        options = {
          "awslogs-group"         = aws_cloudwatch_log_group.backend.name
          "awslogs-region"        = data.aws_region.current.id
          "awslogs-stream-prefix" = "ecs"
        }
      }
    }
  ])

  # (Optional) A map of tags to assign to the resource.
  tags = {
    Name      = local.ecs_backend.name
    NameShort = var.ecs.backend.name_short
  }

  lifecycle {
    ignore_changes = [
      tags["CreatedAt"],
      tags["CreatedDate"]
    ]
  }
}

# [ECS (Elastic Container Service)]
# Provides an ECS service that manages the desired number of tasks.
# 指定数のバックエンドタスクを常時維持するECSサービス。ALBと連携しトラフィックを分散する。
resource "aws_ecs_service" "backend" {
  # refs: https://registry.terraform.io/providers/hashicorp/aws/latest/docs/resources/ecs_service

  # (Required) Name of the service (up to 255 letters, numbers, hyphens, and underscores).
  name = local.ecs_backend.name

  # (Required) ARN of an ECS cluster.
  cluster = aws_ecs_cluster.this.id

  # (Required) Family and revision (family:revision) or full ARN of the task definition.
  task_definition = aws_ecs_task_definition.backend.arn

  # (Optional) Number of instances of the task definition to place and keep running.
  desired_count = var.ecs.backend.desired_count

  # (Optional) Launch type on which to run your service. Valid values are EC2, FARGATE, and EXTERNAL.
  launch_type = "FARGATE"

  network_configuration {
    # (Required) Subnets associated with the task or service.
    subnets = aws_subnet.private[*].id

    # (Optional) Security groups associated with the task or service.
    security_groups = [aws_security_group.ecs.id]

    # (Optional) Assign a public IP address to the ENI. Default false.
    assign_public_ip = false
  }

  load_balancer {
    # (Required for ALB/NLB) ARN of the Load Balancer target group to associate with the service.
    target_group_arn = aws_lb_target_group.backend.arn

    # (Required) Name of the container to associate with the load balancer.
    container_name = "backend"

    # (Required) Port on the container to associate with the load balancer.
    container_port = var.ecs.backend.container_port
  }

  # (Optional) A map of tags to assign to the resource.
  tags = {
    Name      = local.ecs_backend.name
    NameShort = var.ecs.backend.name_short
  }

  lifecycle {
    ignore_changes = [
      tags["CreatedAt"],
      tags["CreatedDate"]
    ]
  }

  depends_on = [aws_lb_listener.http]
}
