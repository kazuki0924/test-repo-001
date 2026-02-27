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

# This test validates default values for the github_actions variable

run "unit_test_github_actions_default_values" {
  command = plan

  variables {
    is_test = true
    common  = var.defaults.common
  }

  # Test default repository_access_level
  assert {
    condition     = var.github_actions.repository_access_level.enabled == false
    error_message = "github_actions.repository_access_level.enabled should default to false"
  }

  assert {
    condition     = var.github_actions.repository_access_level.access_level == "none"
    error_message = "github_actions.repository_access_level.access_level should default to 'none'"
  }

  # Test default repository_permissions
  assert {
    condition     = var.github_actions.repository_permissions.enabled == false
    error_message = "github_actions.repository_permissions.enabled should default to false"
  }
}

run "unit_test_github_actions_repository_access_level_organization" {
  command = plan

  variables {
    is_test = true
    common  = var.defaults.common
    github_actions = {
      repository_access_level = {
        enabled      = true
        access_level = "organization"
      }
    }
  }

  # Test organization access level
  assert {
    condition     = var.github_actions.repository_access_level.access_level == "organization"
    error_message = "github_actions.repository_access_level.access_level should be 'organization'"
  }

  # Test that repository access level resource is created
  assert {
    condition     = length(github_actions_repository_access_level.this) == 1
    error_message = "github_actions_repository_access_level should be created when enabled"
  }
}

run "unit_test_github_actions_repository_access_level_disabled" {
  command = plan

  variables {
    is_test = true
    common  = var.defaults.common
  }

  # Test that repository access level resource is not created when disabled
  assert {
    condition     = length(github_actions_repository_access_level.this) == 0
    error_message = "github_actions_repository_access_level should not be created when disabled"
  }
}

run "unit_test_github_actions_repository_permissions_enabled" {
  command = plan

  variables {
    is_test = true
    common  = var.defaults.common
    github_actions = {
      repository_permissions = {
        enabled = true
      }
    }
  }

  # Test that repository permissions resource is created
  assert {
    condition     = length(github_actions_repository_permissions.this) == 1
    error_message = "github_actions_repository_permissions should be created when enabled"
  }
}

run "unit_test_github_actions_repository_permissions_disabled" {
  command = plan

  variables {
    is_test = true
    common  = var.defaults.common
  }

  # Test that repository permissions resource is not created when disabled
  assert {
    condition     = length(github_actions_repository_permissions.this) == 0
    error_message = "github_actions_repository_permissions should not be created when disabled"
  }
}

# This test validates default values for the github_actions_secrets variable

run "unit_test_github_actions_secrets_default_values" {
  command = plan

  variables {
    is_test = true
    common  = var.defaults.common
  }

  # Test default secrets has EXAMPLE_SECRET
  assert {
    condition     = contains(keys(var.github_actions_secrets.repository), "EXAMPLE_SECRET")
    error_message = "github_actions_secrets.repository should contain 'EXAMPLE_SECRET' by default"
  }
}

# This test validates environment variables flattening logic

run "unit_test_github_actions_environment_variables_flattening" {
  command = plan

  variables {
    is_test = true
    common  = var.defaults.common
    github_actions = {
      variables = {
        repository = {}
        environment = {
          dev = {
            MY_VAR = "dev-value"
          }
          prod = {
            MY_VAR = "prod-value"
          }
        }
      }
    }
  }

  # Test that environment variables are properly flattened
  assert {
    condition     = length(local.environment_variables) == 2
    error_message = "local.environment_variables should have 2 entries (dev + prod)"
  }
}

# This test validates github_apps default values

run "unit_test_github_apps_default_values" {
  command = plan

  variables {
    is_test = true
    common  = var.defaults.common
  }

  # Test default github_apps
  assert {
    condition     = length(var.github_apps) == 1
    error_message = "github_apps should have 1 entry by default"
  }

  assert {
    condition     = var.github_apps[0].name == "xev-vpp-cicd"
    error_message = "default github_apps[0].name should be 'xev-vpp-cicd'"
  }

  assert {
    condition     = var.github_apps[0].installation_id == "994178"
    error_message = "default github_apps[0].installation_id should be '994178'"
  }
}
