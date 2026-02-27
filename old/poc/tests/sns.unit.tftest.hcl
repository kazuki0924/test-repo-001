# SNS unit tests

run "unit_test_sns_sms_defaults" {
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

  # Test SNS SMS preferences default type is Transactional
  assert {
    condition     = aws_sns_sms_preferences.this.default_sms_type == "Transactional"
    error_message = "SNS SMS default type should be Transactional"
  }

  # Test SNS SMS monthly spend limit default
  assert {
    condition     = aws_sns_sms_preferences.this.monthly_spend_limit == 1
    error_message = "SNS SMS monthly spend limit should default to 1"
  }

  # Test SNS SMS delivery status sampling rate default
  assert {
    condition     = aws_sns_sms_preferences.this.delivery_status_success_sampling_rate == 100
    error_message = "SNS SMS delivery status sampling rate should default to 100"
  }

  # Test SNS topic name follows naming convention
  assert {
    condition     = aws_sns_topic.sms.name == "test-dev-sns-sms-notifications-delete-me"
    error_message = "SNS topic name should follow the naming convention"
  }

  # Test SNS topic display name default
  assert {
    condition     = aws_sns_topic.sms.display_name == "SMS Notifications"
    error_message = "SNS topic display name should default to 'SMS Notifications'"
  }

  # Test SNS topic tags
  assert {
    condition     = aws_sns_topic.sms.tags.Name == "test-dev-sns-sms-notifications-delete-me"
    error_message = "SNS topic Name tag should match the topic name"
  }

  assert {
    condition     = aws_sns_topic.sms.tags.NameShort == "sms-notifications"
    error_message = "SNS topic NameShort tag should be 'sms-notifications'"
  }

  # Test ECS task role SNS policy name
  assert {
    condition     = aws_iam_role_policy.ecs_task_sns.name == "test-dev-iam-role-ecs-task-backend-delete-me-sns"
    error_message = "ECS task SNS policy name should follow the naming convention"
  }
}
