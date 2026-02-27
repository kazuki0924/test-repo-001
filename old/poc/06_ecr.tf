locals {
  ecr = merge(var.ecr, {
    backend = merge(var.ecr.backend, {
      repository_name = var.ecr.backend.use_name_short_for_resource_name ? var.ecr.backend.name_short : "${var.common.prefix}${var.ecr.resource_prefix}${var.ecr.backend.name_short}${var.common.suffix}"
    })
  })
}

# [ECR (Elastic Container Registry)]
# Provides an ECR Repository resource for storing backend Docker images.
# バックエンドアプリケーションのDockerイメージを格納するECRrepository。プッシュ時のイメージスキャンを有効化。

resource "aws_ecr_repository" "backend" {
  # refs: https://registry.terraform.io/providers/hashicorp/aws/latest/docs/resources/ecr_repository

  # (Required) Name of the repository.
  name = local.ecr.backend.repository_name

  # (Optional) Controls whether the repository can be deleted even if it contains images.
  force_delete = var.common.env != "prod"

  # (Optional) Controls whether image tags can be overwritten. IMMUTABLE or MUTABLE.
  image_tag_mutability = var.ecr.backend.image_tag_mutability

  # (Optional) Configuration block for image scanning.
  image_scanning_configuration {
    # (Required) Indicates whether images are scanned after being pushed to the repository.
    scan_on_push = true
  }

  # (Optional) Encryption configuration.
  encryption_configuration {
    # (Optional) The encryption type to use. Valid values: AES256, KMS.
    encryption_type = "AES256"
  }

  # (Optional) A map of tags to assign to the resource.
  tags = {
    Name      = local.ecr.backend.repository_name
    NameShort = "${var.ecr.resource_prefix}${var.ecr.backend.name_short}"
  }

  lifecycle {
    ignore_changes = [
      tags["CreatedAt"],
      tags["CreatedDate"]
    ]
  }
}
