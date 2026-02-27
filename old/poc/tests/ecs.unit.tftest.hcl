# ECS unit tests

run "unit_test_ecs_default_values" {
  command = plan

  variables {
    is_test = true
    common = {
      system    = "test"
      env       = "dev"
      prefix    = "test-dev-"
      suffix    = "-delete-me"
      provider  = "aws"
      module    = "poc"
      repo_root = "/tmp/test"
      github = {
        org                    = "test-org"
        repo                   = "test-repo"
        main_branch            = "dev"
        git_branching_strategy = "GitLabFlow"
        phase                  = "IN_ACTIVE_DEVELOPMENT"
      }
      aws = {
        region           = "ap-northeast-1"
        secondary_region = "us-east-1"
        default_tags = {
          ManagedBy   = "Terraform"
          CreatedAt   = "2024-01-01T00:00:00Z"
          CreatedDate = "2024-01-01"
          SystemName  = "test"
          Env         = "dev"
          Org         = "test-org"
          Repo        = "test-repo"
        }
      }
      terraform = {
        timeouts = {
          non-prod = {
            create = "10m"
            update = "10m"
            delete = "20m"
          }
          prod = {
            create = "30m"
            update = "30m"
            delete = "60m"
          }
        }
      }
    }
    domain_name = "poc.example.com"
  }

  # Test ECS cluster name follows naming convention
  assert {
    condition     = aws_ecs_cluster.this.name == "test-dev-ecs-poc-delete-me"
    error_message = "ECS cluster name should follow the naming convention"
  }

  # Test ECS task definition uses FARGATE
  assert {
    condition     = contains(aws_ecs_task_definition.backend.requires_compatibilities, "FARGATE")
    error_message = "ECS task definition should use FARGATE"
  }

  # Test ECS task definition CPU default
  assert {
    condition     = aws_ecs_task_definition.backend.cpu == "256"
    error_message = "ECS task CPU should default to 256"
  }

  # Test ECS task definition memory default
  assert {
    condition     = aws_ecs_task_definition.backend.memory == "512"
    error_message = "ECS task memory should default to 512"
  }

  # Test ECS service desired count default
  assert {
    condition     = aws_ecs_service.backend.desired_count == 1
    error_message = "ECS service desired count should default to 1 for POC"
  }

  # Test ECR repository name follows naming convention
  assert {
    condition     = aws_ecr_repository.backend.name == "test-dev-ecr-backend-delete-me"
    error_message = "ECR repository name should follow the naming convention"
  }

  # Test ECR force_delete is true for non-prod
  assert {
    condition     = aws_ecr_repository.backend.force_delete == true
    error_message = "ECR force_delete should be true for non-prod environments"
  }

}
