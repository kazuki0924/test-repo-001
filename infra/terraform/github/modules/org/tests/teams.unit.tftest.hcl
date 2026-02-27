# requirements:
# - `terragrunt init` ran in infra/terraform/{provider}/environments/dev/{module}
# - `terraform init` ran in infra/terraform/{provider}/modules/{module}

# refs:
# - https://developer.hashicorp.com/terraform/language/tests
# - https://developer.hashicorp.com/terraform/cli/commands/test
# - https://developer.hashicorp.com/terraform/cli/test
# - https://developer.hashicorp.com/terraform/language/tests#modules

mock_provider "github" {}
mock_provider "aws" {}

# This test validates default values for the teams variable

run "unit_test_teams_default_values" {
  command = plan

  variables {
    is_test = true
    common  = var.defaults.common
  }

  # Test default teams list
  assert {
    condition     = length(var.teams) == 1
    error_message = "teams should have 1 entry by default"
  }

  # Test default team name
  assert {
    condition     = var.teams[0].name == "my-team"
    error_message = "default team name should be 'my-team'"
  }

  # Test default team privacy
  assert {
    condition     = var.teams[0].privacy == "closed"
    error_message = "default team privacy should be 'closed'"
  }

  # Test default team members
  assert {
    condition     = length(var.teams[0].members) == 1
    error_message = "default team should have 1 member"
  }

  assert {
    condition     = var.teams[0].members[0].username == "username"
    error_message = "default team member username should be 'username'"
  }

  assert {
    condition     = var.teams[0].members[0].role == "member"
    error_message = "default team member role should be 'member'"
  }
}

run "unit_test_teams_resource_creation" {
  command = plan

  variables {
    is_test = true
    common  = var.defaults.common
  }

  # Test that a team resource is created for each team
  assert {
    condition     = length(github_team.this) == 1
    error_message = "should create 1 team resource by default"
  }

  # Test team name matches variable
  assert {
    condition     = github_team.this["my-team"].name == "my-team"
    error_message = "team resource name should match variable"
  }

  # Test team privacy
  assert {
    condition     = github_team.this["my-team"].privacy == "closed"
    error_message = "team resource privacy should be 'closed'"
  }
}

run "unit_test_teams_multiple" {
  command = plan

  variables {
    is_test = true
    common  = var.defaults.common
    teams = [
      {
        name        = "sre-team"
        description = "SRE Team"
        privacy     = "closed"
        members = [
          {
            username = "sre-user-1"
            role     = "maintainer"
          },
          {
            username = "sre-user-2"
            role     = "member"
          }
        ]
      },
      {
        name        = "dev-team"
        description = "Development Team"
        privacy     = "secret"
        members = [
          {
            username = "dev-user-1"
            role     = "member"
          }
        ]
      }
    ]
  }

  # Test that 2 team resources are created
  assert {
    condition     = length(github_team.this) == 2
    error_message = "should create 2 team resources"
  }

  # Test SRE team
  assert {
    condition     = github_team.this["sre-team"].name == "sre-team"
    error_message = "sre-team name should be correct"
  }

  assert {
    condition     = github_team.this["sre-team"].description == "SRE Team"
    error_message = "sre-team description should be 'SRE Team'"
  }

  assert {
    condition     = github_team.this["sre-team"].privacy == "closed"
    error_message = "sre-team privacy should be 'closed'"
  }

  # Test dev team
  assert {
    condition     = github_team.this["dev-team"].privacy == "secret"
    error_message = "dev-team privacy should be 'secret'"
  }

  # Test team members are created for each team
  assert {
    condition     = length(github_team_members.this) == 2
    error_message = "should create team_members for each of the 2 teams"
  }
}

run "unit_test_teams_member_roles" {
  command = plan

  variables {
    is_test = true
    common  = var.defaults.common
    teams = [
      {
        name = "test-team"
        members = [
          {
            username = "maintainer-user"
            role     = "maintainer"
          },
          {
            username = "member-user"
            role     = "member"
          }
        ]
      }
    ]
  }

  # Test team variable configuration
  assert {
    condition     = var.teams[0].members[0].role == "maintainer"
    error_message = "first member role should be 'maintainer'"
  }

  assert {
    condition     = var.teams[0].members[1].role == "member"
    error_message = "second member role should be 'member'"
  }
}
