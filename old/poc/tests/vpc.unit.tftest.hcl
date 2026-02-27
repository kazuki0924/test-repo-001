# VPC unit tests

run "unit_test_vpc_default_values" {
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

  # Test VPC CIDR block default
  assert {
    condition     = aws_vpc.this.cidr_block == "10.0.0.0/16"
    error_message = "VPC CIDR block should default to 10.0.0.0/16"
  }

  # Test VPC DNS hostnames enabled
  assert {
    condition     = aws_vpc.this.enable_dns_hostnames == true
    error_message = "VPC DNS hostnames should be enabled by default"
  }

  # Test VPC DNS support enabled
  assert {
    condition     = aws_vpc.this.enable_dns_support == true
    error_message = "VPC DNS support should be enabled by default"
  }

  # Test VPC name follows naming convention
  assert {
    condition     = aws_vpc.this.tags["Name"] == "test-dev-vpc-poc-delete-me"
    error_message = "VPC name should follow the naming convention"
  }

  # Test public subnet count
  assert {
    condition     = length(aws_subnet.public) == 2
    error_message = "Should create 2 public subnets by default"
  }

  # Test private subnet count
  assert {
    condition     = length(aws_subnet.private) == 2
    error_message = "Should create 2 private subnets by default"
  }
}
