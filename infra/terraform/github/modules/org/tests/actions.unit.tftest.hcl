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

# This test validates default values for the org_github_actions variable

run "unit_test_org_github_actions_default_values" {
  command = plan

  variables {
    is_test = true
    common  = var.defaults.common
  }

  # Test default variables map is empty
  assert {
    condition     = length(var.org_github_actions.variables) == 0
    error_message = "org_github_actions.variables should default to empty map"
  }

  # Test default secrets map is empty
  assert {
    condition     = length(var.org_github_actions.secrets) == 0
    error_message = "org_github_actions.secrets should default to empty map"
  }

  # Test default selected_repository_ids is empty
  assert {
    condition     = length(var.org_github_actions.selected_repository_ids) == 0
    error_message = "org_github_actions.selected_repository_ids should default to empty list"
  }
}

run "unit_test_org_github_actions_no_resources_by_default" {
  command = plan

  variables {
    is_test = true
    common  = var.defaults.common
  }

  # Test no org secret resources created by default
  assert {
    condition     = length(github_actions_organization_secret.this) == 0
    error_message = "no org secret resources should be created by default"
  }

  # Test no org variable resources created by default
  assert {
    condition     = length(github_actions_organization_variable.this) == 0
    error_message = "no org variable resources should be created by default"
  }

  # Test no secret repository resources created by default
  assert {
    condition     = length(github_actions_organization_secret_repositories.this) == 0
    error_message = "no org secret repository resources should be created by default"
  }

  # Test no variable repository resources created by default
  assert {
    condition     = length(github_actions_organization_variable_repositories.this) == 0
    error_message = "no org variable repository resources should be created by default"
  }
}

run "unit_test_org_github_actions_with_variables" {
  command = plan

  variables {
    is_test = true
    common  = var.defaults.common
    org_github_actions = {
      variables = {
        MY_ORG_VAR = {
          value      = "org-value"
          visibility = "private"
        }
        ANOTHER_VAR = {
          value      = "another-value"
          visibility = "all"
        }
      }
    }
  }

  # Test that org variable resources are created
  assert {
    condition     = length(github_actions_organization_variable.this) == 2
    error_message = "should create 2 org variable resources"
  }
}

run "unit_test_org_github_actions_with_selected_visibility" {
  command = plan

  variables {
    is_test = true
    common  = var.defaults.common
    org_github_actions = {
      variables = {
        SELECTED_VAR = {
          value      = "selected-value"
          visibility = "selected"
        }
        PRIVATE_VAR = {
          value      = "private-value"
          visibility = "private"
        }
      }
      selected_repository_ids = [12345]
    }
  }

  # Test that org variable repository resources are created for selected visibility
  assert {
    condition     = length(github_actions_organization_variable_repositories.this) == 1
    error_message = "should create 1 org variable repository resource for selected visibility"
  }
}

# This test validates default values for the org_github_actions_secrets variable

run "unit_test_org_github_actions_secrets_default_values" {
  command = plan

  variables {
    is_test = true
    common  = var.defaults.common
  }

  # Test default secrets map is empty
  assert {
    condition     = length(var.org_github_actions_secrets) == 0
    error_message = "org_github_actions_secrets should default to empty map"
  }
}

# This test validates default values for the org_workflow_permissions variable

run "unit_test_org_workflow_permissions_default_values" {
  command = plan

  variables {
    is_test = true
    common  = var.defaults.common
  }

  # Test default default_workflow_permissions
  assert {
    condition     = var.org_workflow_permissions.default_workflow_permissions == "read"
    error_message = "org_workflow_permissions.default_workflow_permissions should default to 'read'"
  }

  # Test default can_approve_pull_request_reviews
  assert {
    condition     = var.org_workflow_permissions.can_approve_pull_request_reviews == false
    error_message = "org_workflow_permissions.can_approve_pull_request_reviews should default to false"
  }
}

run "unit_test_org_workflow_permissions_resource_configuration" {
  command = plan

  variables {
    is_test = true
    common  = var.defaults.common
  }

  # Test workflow permissions resource configuration
  assert {
    condition     = github_actions_organization_workflow_permissions.this.default_workflow_permissions == "read"
    error_message = "workflow permissions default_workflow_permissions should be 'read'"
  }

  assert {
    condition     = github_actions_organization_workflow_permissions.this.can_approve_pull_request_reviews == false
    error_message = "workflow permissions can_approve_pull_request_reviews should be false"
  }
}

run "unit_test_org_workflow_permissions_custom" {
  command = plan

  variables {
    is_test = true
    common  = var.defaults.common
    org_workflow_permissions = {
      default_workflow_permissions     = "write"
      can_approve_pull_request_reviews = true
    }
  }

  # Test custom workflow permissions
  assert {
    condition     = github_actions_organization_workflow_permissions.this.default_workflow_permissions == "write"
    error_message = "workflow permissions default_workflow_permissions should be 'write'"
  }

  assert {
    condition     = github_actions_organization_workflow_permissions.this.can_approve_pull_request_reviews == true
    error_message = "workflow permissions can_approve_pull_request_reviews should be true"
  }
}
