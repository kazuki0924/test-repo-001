# [ECR (Elastic Container Registry)]
# Provides an Elastic Container Registry Repository.
# バックエンドAPIのDockerイメージを保存するECRrepository。プッシュ時のイメージスキャンを有効にしセキュリティを確保する。

locals {
  ecr = {
    name = var.ecs.use_name_short_for_resource_name ? var.ecs.backend.name_short : "${var.common.prefix}${var.ecs.resource_prefix}${var.ecs.backend.name_short}${var.common.suffix}"
  }
}

resource "aws_ecr_repository" "backend" {
  # refs: https://registry.terraform.io/providers/hashicorp/aws/latest/docs/resources/ecr_repository

  # (Required) Name of the repository.
  name = local.ecr.name

  # (Optional) The tag mutability setting for the repository. Must be one of: MUTABLE or IMMUTABLE.
  image_tag_mutability = var.ecs.backend.image_tag_mutability

  # (Optional) If true, will delete the repository even if it contains images. Defaults to false.
  # Enable force_delete in non-prod for easier cleanup, disable in prod to prevent accidental deletion.
  # 非本番環境ではクリーンアップを容易にするため有効化、本番環境では誤削除防止のため無効化。
  force_delete = true

  image_scanning_configuration {
    # (Required) Indicates whether images are scanned after being pushed to the repository.
    scan_on_push = true
  }

  # (Optional) Encryption configuration for the repository.
  encryption_configuration {
    # (Optional) The encryption type to use for the repository. Valid values are AES256 or KMS.
    encryption_type = "AES256"
  }

  # (Optional) A map of tags to assign to the resource.
  tags = {
    Name      = local.ecr.name
    NameShort = var.ecs.backend.name_short
  }

  lifecycle {
    ignore_changes = [
      tags["CreatedAt"],
      tags["CreatedDate"]
    ]
  }
}

# [ECR (Elastic Container Registry)]
# Manages an ECR repository lifecycle policy.
# 古いイメージを自動削除するライフサイクルポリシー。ストレージコストの増加を防止する。
resource "aws_ecr_lifecycle_policy" "backend" {
  # refs: https://registry.terraform.io/providers/hashicorp/aws/latest/docs/resources/ecr_lifecycle_policy

  # (Required) Name of the repository to apply the policy.
  repository = aws_ecr_repository.backend.name

  # (Required) The policy document. This is a JSON formatted string.
  policy = jsonencode({
    rules = [
      {
        rulePriority = 1
        description  = "Keep last 10 images"
        selection = {
          tagStatus   = "any"
          countType   = "imageCountMoreThan"
          countNumber = 10
        }
        action = {
          type = "expire"
        }
      }
    ]
  })
}
