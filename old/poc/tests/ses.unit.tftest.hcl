# SES unit tests

run "unit_test_ses_domain_identity" {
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

  # Test SES domain identity uses the domain name
  assert {
    condition     = aws_ses_domain_identity.this.domain == "poc.example.com"
    error_message = "SES domain identity should use the domain_name variable"
  }

  # Test SES DKIM is configured for the correct domain
  assert {
    condition     = aws_ses_domain_dkim.this.domain == "poc.example.com"
    error_message = "SES DKIM should be configured for the domain_name"
  }

  # Test SES domain MAIL FROM uses the correct subdomain
  assert {
    condition     = aws_ses_domain_mail_from.this.mail_from_domain == "mail.poc.example.com"
    error_message = "SES MAIL FROM domain should be mail.poc.example.com"
  }

  # Test SES MAIL FROM behavior on MX failure defaults to UseDefaultValue
  assert {
    condition     = aws_ses_domain_mail_from.this.behavior_on_mx_failure == "UseDefaultValue"
    error_message = "SES MAIL FROM behavior_on_mx_failure should default to UseDefaultValue"
  }

  # Test SES verification TXT record name
  assert {
    condition     = aws_route53_record.ses_verification.name == "_amazonses.poc.example.com"
    error_message = "SES verification record name should be _amazonses.poc.example.com"
  }

  # Test SES verification TXT record type
  assert {
    condition     = aws_route53_record.ses_verification.type == "TXT"
    error_message = "SES verification record type should be TXT"
  }

  # Test SES SPF record name
  assert {
    condition     = aws_route53_record.ses_spf.name == "poc.example.com"
    error_message = "SES SPF record name should be the domain name"
  }

  # Test SES SPF record type
  assert {
    condition     = aws_route53_record.ses_spf.type == "TXT"
    error_message = "SES SPF record type should be TXT"
  }

  # Test SES MAIL FROM MX record name
  assert {
    condition     = aws_route53_record.ses_mail_from_mx.name == "mail.poc.example.com"
    error_message = "SES MAIL FROM MX record name should be the mail_from subdomain"
  }

  # Test SES MAIL FROM MX record type
  assert {
    condition     = aws_route53_record.ses_mail_from_mx.type == "MX"
    error_message = "SES MAIL FROM MX record type should be MX"
  }

  # Test SES MAIL FROM SPF record name
  assert {
    condition     = aws_route53_record.ses_mail_from_spf.name == "mail.poc.example.com"
    error_message = "SES MAIL FROM SPF record name should be the mail_from subdomain"
  }

  # Test SES DMARC record name
  assert {
    condition     = aws_route53_record.ses_dmarc.name == "_dmarc.poc.example.com"
    error_message = "SES DMARC record name should be _dmarc.poc.example.com"
  }

  # Test SES DMARC record type
  assert {
    condition     = aws_route53_record.ses_dmarc.type == "TXT"
    error_message = "SES DMARC record type should be TXT"
  }

  # Test 3 DKIM CNAME records are created
  assert {
    condition     = length(aws_route53_record.ses_dkim) == 3
    error_message = "Should create 3 DKIM CNAME records"
  }

  # Test ECS task role SES policy name
  assert {
    condition     = aws_iam_role_policy.ecs_task_ses.name == "test-dev-iam-role-ecs-task-backend-delete-me-ses"
    error_message = "ECS task SES policy name should follow the naming convention"
  }
}
