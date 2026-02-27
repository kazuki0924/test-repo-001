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

# This test validates default values for the organization variable

run "unit_test_organization_default_values" {
  command = plan

  variables {
    is_test = true
    common  = var.defaults.common
  }

  # Test default name
  assert {
    condition     = var.organization.name == "my-org"
    error_message = "organization.name should default to 'my-org'"
  }

  # Test default billing_email
  assert {
    condition     = var.organization.billing_email == "billing@my-org.example.com"
    error_message = "organization.billing_email should default to 'billing@my-org.example.com'"
  }

  # Test default has_organization_projects
  assert {
    condition     = var.organization.has_organization_projects == true
    error_message = "organization.has_organization_projects should default to true"
  }

  # Test default has_repository_projects
  assert {
    condition     = var.organization.has_repository_projects == true
    error_message = "organization.has_repository_projects should default to true"
  }

  # Test default default_repository_permission
  assert {
    condition     = var.organization.default_repository_permission == "read"
    error_message = "organization.default_repository_permission should default to 'read'"
  }

  # Test default members_can_create_repositories
  assert {
    condition     = var.organization.members_can_create_repositories == true
    error_message = "organization.members_can_create_repositories should default to true"
  }

  # Test default members_can_create_public_repositories (false for security)
  assert {
    condition     = var.organization.members_can_create_public_repositories == false
    error_message = "organization.members_can_create_public_repositories should default to false"
  }

  # Test default members_can_create_private_repositories
  assert {
    condition     = var.organization.members_can_create_private_repositories == true
    error_message = "organization.members_can_create_private_repositories should default to true"
  }

  # Test default members_can_create_internal_repositories (Enterprise only)
  assert {
    condition     = var.organization.members_can_create_internal_repositories == false
    error_message = "organization.members_can_create_internal_repositories should default to false"
  }
}

run "unit_test_organization_page_settings_defaults" {
  command = plan

  variables {
    is_test = true
    common  = var.defaults.common
  }

  # Test default members_can_create_pages
  assert {
    condition     = var.organization.members_can_create_pages == true
    error_message = "organization.members_can_create_pages should default to true"
  }

  # Test default members_can_create_public_pages (false for security)
  assert {
    condition     = var.organization.members_can_create_public_pages == false
    error_message = "organization.members_can_create_public_pages should default to false"
  }

  # Test default members_can_create_private_pages
  assert {
    condition     = var.organization.members_can_create_private_pages == true
    error_message = "organization.members_can_create_private_pages should default to true"
  }
}

run "unit_test_organization_security_defaults" {
  command = plan

  variables {
    is_test = true
    common  = var.defaults.common
  }

  # Test default members_can_fork_private_repositories (true for IN_ACTIVE_DEVELOPMENT, overridden to false in MAINTENANCE)
  assert {
    condition     = var.organization.members_can_fork_private_repositories == true
    error_message = "organization.members_can_fork_private_repositories should default to true"
  }

  # Test default web_commit_signoff_required
  assert {
    condition     = var.organization.web_commit_signoff_required == false
    error_message = "organization.web_commit_signoff_required should default to false"
  }

  # Test default advanced_security_enabled_for_new_repositories (false by default; paid feature)
  assert {
    condition     = var.organization.advanced_security_enabled_for_new_repositories == false
    error_message = "organization.advanced_security_enabled_for_new_repositories should default to false"
  }

  # Test default dependabot_alerts_enabled_for_new_repositories
  assert {
    condition     = var.organization.dependabot_alerts_enabled_for_new_repositories == true
    error_message = "organization.dependabot_alerts_enabled_for_new_repositories should default to true"
  }

  # Test default dependabot_security_updates_enabled_for_new_repositories
  assert {
    condition     = var.organization.dependabot_security_updates_enabled_for_new_repositories == true
    error_message = "organization.dependabot_security_updates_enabled_for_new_repositories should default to true"
  }

  # Test default dependency_graph_enabled_for_new_repositories
  assert {
    condition     = var.organization.dependency_graph_enabled_for_new_repositories == true
    error_message = "organization.dependency_graph_enabled_for_new_repositories should default to true"
  }

  # Test default secret_scanning_enabled_for_new_repositories
  assert {
    condition     = var.organization.secret_scanning_enabled_for_new_repositories == false
    error_message = "organization.secret_scanning_enabled_for_new_repositories should default to false"
  }

  # Test default secret_scanning_push_protection_enabled_for_new_repositories
  assert {
    condition     = var.organization.secret_scanning_push_protection_enabled_for_new_repositories == false
    error_message = "organization.secret_scanning_push_protection_enabled_for_new_repositories should default to false"
  }
}

run "unit_test_organization_settings_resource_configuration" {
  command = plan

  variables {
    is_test = true
    common  = var.defaults.common
  }

  # Test organization settings name comes from var.common.github.org (no redundancy)
  assert {
    condition     = github_organization_settings.this.name == "test-org"
    error_message = "organization settings name should match var.common.github.org"
  }

  assert {
    condition     = github_organization_settings.this.default_repository_permission == "read"
    error_message = "organization settings default_repository_permission should be 'read'"
  }

  assert {
    condition     = github_organization_settings.this.members_can_create_public_repositories == false
    error_message = "organization settings members_can_create_public_repositories should be false"
  }

  # IN_ACTIVE_DEVELOPMENT: members_can_fork_private_repositories uses variable default (true)
  assert {
    condition     = github_organization_settings.this.members_can_fork_private_repositories == true
    error_message = "organization settings members_can_fork_private_repositories should be true in IN_ACTIVE_DEVELOPMENT"
  }
}

run "unit_test_organization_custom_settings" {
  command = plan

  variables {
    is_test = true
    common = merge(var.defaults.common, {
      github = merge(var.defaults.common.github, {
        org = "custom-org"
      })
    })
    organization = {
      billing_email                   = "billing@example.com"
      default_repository_permission   = "write"
      members_can_create_repositories = false
    }
  }

  # Test organization name comes from common.github.org
  assert {
    condition     = github_organization_settings.this.name == "custom-org"
    error_message = "organization settings name should come from var.common.github.org"
  }

  assert {
    condition     = github_organization_settings.this.billing_email == "billing@example.com"
    error_message = "organization settings billing_email should be 'billing@example.com'"
  }

  assert {
    condition     = github_organization_settings.this.default_repository_permission == "write"
    error_message = "organization settings default_repository_permission should be 'write'"
  }

  assert {
    condition     = github_organization_settings.this.members_can_create_repositories == false
    error_message = "organization settings members_can_create_repositories should be false"
  }
}

# This test validates phase-based organization settings for MAINTENANCE

run "unit_test_organization_maintenance_strict_settings" {
  command = plan

  variables {
    is_test = true
    common = merge(var.defaults.common, {
      github = merge(var.defaults.common.github, {
        phase = "MAINTENANCE"
      })
    })
  }

  # MAINTENANCE: members_can_create_repositories should be false (strict)
  assert {
    condition     = github_organization_settings.this.members_can_create_repositories == false
    error_message = "members_can_create_repositories should be false in MAINTENANCE phase"
  }

  # MAINTENANCE: members_can_create_private_repositories should be false (strict)
  assert {
    condition     = github_organization_settings.this.members_can_create_private_repositories == false
    error_message = "members_can_create_private_repositories should be false in MAINTENANCE phase"
  }

  # MAINTENANCE: members_can_fork_private_repositories should be false (strict)
  assert {
    condition     = github_organization_settings.this.members_can_fork_private_repositories == false
    error_message = "members_can_fork_private_repositories should be false in MAINTENANCE phase"
  }

  # MAINTENANCE: web_commit_signoff_required should be true (strict)
  assert {
    condition     = github_organization_settings.this.web_commit_signoff_required == true
    error_message = "web_commit_signoff_required should be true in MAINTENANCE phase"
  }

  # MAINTENANCE: default_repository_permission should be "read" (strict)
  assert {
    condition     = github_organization_settings.this.default_repository_permission == "read"
    error_message = "default_repository_permission should be 'read' in MAINTENANCE phase"
  }
}

# This test validates default values for the organization members/memberships

run "unit_test_organization_members_defaults" {
  command = plan

  variables {
    is_test = true
    common  = var.defaults.common
  }

  # Test default members memberships are empty
  assert {
    condition     = length(var.organization.members.memberships.members) == 0
    error_message = "organization.members.memberships.members should default to empty map"
  }

  assert {
    condition     = length(var.organization.members.memberships.admins) == 0
    error_message = "organization.members.memberships.admins should default to empty map"
  }
}

# This test validates default values for the github_enterprise variable

run "unit_test_github_enterprise_default_values" {
  command = plan

  variables {
    is_test = true
    common  = var.defaults.common
  }

  # Test default enterprise slug
  assert {
    condition     = var.github_enterprise.slug == "my-enterprise"
    error_message = "github_enterprise.slug should default to 'my-enterprise'"
  }
}

# This test validates is_org_import default

run "unit_test_is_org_import_default" {
  command = plan

  variables {
    is_test = true
    common  = var.defaults.common
  }

  assert {
    condition     = var.is_org_import == true
    error_message = "is_org_import should default to true"
  }
}
