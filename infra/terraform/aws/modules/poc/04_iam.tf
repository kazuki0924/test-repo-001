# [IAM (Identity & Access Management)]
# Manages IAM roles for ECS task execution and task runtime.
# ECSタスクの実行ロール(ECRからのイメージプルやCloudWatch Logsへの書き込み)とタスクロール(アプリケーションが使用するAWS APIアクセス)を管理する。

locals {
  iam_ecs_execution_role = {
    name = "${var.common.prefix}iam-role-${var.ecs.backend.name_short}-execution${var.common.suffix}"
  }
  iam_ecs_task_role = {
    name = "${var.common.prefix}iam-role-${var.ecs.backend.name_short}-task${var.common.suffix}"
  }
}

# IAM role that grants the ECS agent permission to pull images and write logs.
# ECSエージェントがECRからイメージをプルし、CloudWatch Logsにログを書き込むための実行ロール。
resource "aws_iam_role" "ecs_execution" {
  # refs: https://registry.terraform.io/providers/hashicorp/aws/latest/docs/resources/iam_role

  # (Optional, Forces new resource) Friendly name of the role.
  name = local.iam_ecs_execution_role.name

  # (Required) Policy that grants an entity permission to assume the role.
  assume_role_policy = jsonencode({
    Version = "2012-10-17"
    Statement = [
      {
        Action = "sts:AssumeRole"
        Effect = "Allow"
        Principal = {
          Service = "ecs-tasks.amazonaws.com"
        }
      }
    ]
  })

  # (Optional, Default: 3600) Maximum session duration in seconds.
  max_session_duration = 3600

  # (Optional, Default: false) Whether to force detaching any policies the role has before destroying it.
  force_detach_policies = false

  # (Optional) Key-value mapping of tags for the IAM role.
  tags = {
    Name      = local.iam_ecs_execution_role.name
    NameShort = "${var.ecs.backend.name_short}-execution"
  }

  lifecycle {
    ignore_changes = [
      tags["CreatedAt"],
      tags["CreatedDate"]
    ]
  }
}

# [IAM (Identity & Access Management)]
# Attaches the AWS managed ECS task execution role policy.
# AWSマネージドのECSタスク実行ポリシーをアタッチする。ECRイメージのプルとCloudWatch Logsへの書き込み権限を付与する。
resource "aws_iam_role_policy_attachment" "ecs_execution" {
  # refs: https://registry.terraform.io/providers/hashicorp/aws/latest/docs/resources/iam_role_policy_attachment

  # (Required) The name of the IAM role to which the policy should be applied.
  role = aws_iam_role.ecs_execution.name

  # (Required) The ARN of the policy you want to apply.
  policy_arn = "arn:aws:iam::aws:policy/service-role/AmazonECSTaskExecutionRolePolicy"
}

# IAM role that the running container assumes for AWS API calls.
# コンテナ内のアプリケーションがAWS APIを呼び出す際に使用するタスクロール。最小権限の原則に基づき必要な権限のみ付与する。
resource "aws_iam_role" "ecs_task" {
  # refs: https://registry.terraform.io/providers/hashicorp/aws/latest/docs/resources/iam_role

  # (Optional, Forces new resource) Friendly name of the role.
  name = local.iam_ecs_task_role.name

  # (Required) Policy that grants an entity permission to assume the role.
  assume_role_policy = jsonencode({
    Version = "2012-10-17"
    Statement = [
      {
        Action = "sts:AssumeRole"
        Effect = "Allow"
        Principal = {
          Service = "ecs-tasks.amazonaws.com"
        }
      }
    ]
  })

  # (Optional, Default: 3600) Maximum session duration in seconds.
  max_session_duration = 3600

  # (Optional, Default: false) Whether to force detaching any policies the role has before destroying it.
  force_detach_policies = false

  # (Optional) Key-value mapping of tags for the IAM role.
  tags = {
    Name      = local.iam_ecs_task_role.name
    NameShort = "${var.ecs.backend.name_short}-task"
  }

  lifecycle {
    ignore_changes = [
      tags["CreatedAt"],
      tags["CreatedDate"]
    ]
  }
}
