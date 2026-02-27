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

# This test validates default values for the repository variable

run "unit_test_repository_default_values" {
  command = plan

  variables {
    is_test = true
    common  = var.defaults.common
  }

  # Test default visibility
  assert {
    condition     = var.repository.visibility == "private"
    error_message = "repository.visibility should default to 'private'"
  }

  # Test default git_branching_strategy from common variable
  assert {
    condition     = var.common.github.git_branching_strategy == "GitLabFlow"
    error_message = "common.github.git_branching_strategy should default to 'GitLabFlow'"
  }

  # Test default is_template
  assert {
    condition     = var.repository.is_template == false
    error_message = "repository.is_template should default to false"
  }

  # Test default allow_auto_merge
  assert {
    condition     = var.repository.allow_auto_merge == true
    error_message = "repository.allow_auto_merge should default to true"
  }

  # Test default enable_vulnerability_alerts
  assert {
    condition     = var.repository.enable_vulnerability_alerts == true
    error_message = "repository.enable_vulnerability_alerts should default to true"
  }

  # Test default advanced_security is enabled
  assert {
    condition     = var.repository.advanced_security.enable == false
    error_message = "repository.advanced_security.enable should default to false"
  }

  # Test default topics
  assert {
    condition     = contains(var.repository.topics, "terraform")
    error_message = "repository.topics should contain 'terraform'"
  }

  assert {
    condition     = contains(var.repository.topics, "aws")
    error_message = "repository.topics should contain 'aws'"
  }

  assert {
    condition     = contains(var.repository.topics, "github-actions")
    error_message = "repository.topics should contain 'github-actions'"
  }

  # Test default collaborators enabled
  assert {
    condition     = var.repository.collaborators.enabled == true
    error_message = "repository.collaborators.enabled should default to true"
  }
}

run "unit_test_repository_resource_configuration" {
  command = plan

  variables {
    is_test = true
    common  = var.defaults.common
  }

  # Test repository name falls back to common.github.repo
  assert {
    condition     = github_repository.this.name == "test-repo"
    error_message = "repository name should fallback to var.common.github.repo when var.repository.name is null"
  }

  # Test merge strategies
  assert {
    condition     = github_repository.this.allow_merge_commit == false
    error_message = "allow_merge_commit should be false"
  }

  assert {
    condition     = github_repository.this.allow_squash_merge == true
    error_message = "allow_squash_merge should be true"
  }

  assert {
    condition     = github_repository.this.allow_rebase_merge == false
    error_message = "allow_rebase_merge should be false"
  }

  # Test squash merge settings
  assert {
    condition     = github_repository.this.squash_merge_commit_title == "PR_TITLE"
    error_message = "squash_merge_commit_title should be 'PR_TITLE'"
  }

  assert {
    condition     = github_repository.this.squash_merge_commit_message == "COMMIT_MESSAGES"
    error_message = "squash_merge_commit_message should be 'COMMIT_MESSAGES'"
  }

  # Test features enabled
  assert {
    condition     = github_repository.this.has_issues == true
    error_message = "has_issues should be true"
  }

  assert {
    condition     = github_repository.this.has_discussions == true
    error_message = "has_discussions should be true"
  }

  assert {
    condition     = github_repository.this.has_projects == true
    error_message = "has_projects should be true"
  }

  assert {
    condition     = github_repository.this.has_wiki == true
    error_message = "has_wiki should be true"
  }

  # Test archive settings
  assert {
    condition     = github_repository.this.archived == false
    error_message = "archived should be false"
  }

  assert {
    condition     = github_repository.this.archive_on_destroy == true
    error_message = "archive_on_destroy should be true"
  }

  # Test auto_init
  assert {
    condition     = github_repository.this.auto_init == true
    error_message = "auto_init should be true"
  }

  # Test allow_update_branch
  assert {
    condition     = github_repository.this.allow_update_branch == true
    error_message = "allow_update_branch should be true"
  }
}

run "unit_test_repository_delete_branch_on_merge_git_feature_flow" {
  command = plan

  variables {
    is_test = true
    common = merge(var.defaults.common, {
      github = merge(var.defaults.common.github, {
        git_branching_strategy = "GitFeatureFlow"
      })
    })
  }

  # Test delete_branch_on_merge is false for GitFeatureFlow
  assert {
    condition     = github_repository.this.delete_branch_on_merge == false
    error_message = "delete_branch_on_merge should be false for GitFeatureFlow"
  }
}

run "unit_test_repository_delete_branch_on_merge_other_strategy" {
  command = plan

  variables {
    is_test = true
    common = merge(var.defaults.common, {
      github = merge(var.defaults.common.github, {
        git_branching_strategy = "GitLabFlow"
      })
    })
  }

  # Test delete_branch_on_merge is true for non-GitFeatureFlow
  assert {
    condition     = github_repository.this.delete_branch_on_merge == true
    error_message = "delete_branch_on_merge should be true for non-GitFeatureFlow branching strategies"
  }
}

run "unit_test_repository_custom_name" {
  command = plan

  variables {
    is_test = true
    common  = var.defaults.common
    repository = {
      name = "custom-repo-name"
    }
  }

  # Test repository with custom name
  assert {
    condition     = github_repository.this.name == "custom-repo-name"
    error_message = "repository name should be 'custom-repo-name' when explicitly set"
  }
}

run "unit_test_repository_visibility" {
  command = plan

  variables {
    is_test = true
    common  = var.defaults.common
    repository = {
      visibility = "public"
    }
  }

  # Test custom visibility
  assert {
    condition     = github_repository.this.visibility == "public"
    error_message = "repository visibility should be 'public' when explicitly set"
  }
}

# This test validates the imported_description variable

run "unit_test_imported_description_default" {
  command = plan

  variables {
    is_test = true
    common  = var.defaults.common
  }

  # Test default imported_description
  assert {
    condition     = var.imported_description == "repository description"
    error_message = "imported_description should default to 'repository description'"
  }
}

# This test validates the is_repository_import_self variable

run "unit_test_is_repository_import_self_default" {
  command = plan

  variables {
    is_test = true
    common  = var.defaults.common
  }

  # Test default is_repository_import_self
  assert {
    condition     = var.is_repository_import_self == true
    error_message = "is_repository_import_self should default to true"
  }
}

# This test validates branch creation excludes dev

run "unit_test_branch_creation_excludes_dev" {
  command = plan

  variables {
    is_test = true
    common  = var.defaults.common
  }

  # Test that branches are created for non-dev environments
  assert {
    condition     = length(github_branch.this) == 2
    error_message = "should create 2 branches (stg, prod) excluding dev"
  }
}

# This test validates the default branch is set to var.common.github.main_branch

run "unit_test_default_branch_matches_common_main_branch" {
  command = plan

  variables {
    is_test = true
    common  = var.defaults.common
  }

  # Test default branch matches common.github.main_branch
  assert {
    condition     = github_branch_default.this.branch == var.common.github.main_branch
    error_message = "default branch should match var.common.github.main_branch"
  }

  # Test rename is enabled
  assert {
    condition     = github_branch_default.this.rename == true
    error_message = "branch rename should be true"
  }
}

# This test validates collaborator default configuration

run "unit_test_collaborators_default_empty" {
  command = plan

  variables {
    is_test = true
    common  = var.defaults.common
  }

  # Test collaborators enabled by default
  assert {
    condition     = var.repository.collaborators.enabled == true
    error_message = "collaborators.enabled should default to true"
  }

  # Test default collaborator users is empty
  assert {
    condition     = length(var.repository.collaborators.users) == 0
    error_message = "default collaborator users should be empty"
  }

  # Test default collaborator teams is empty
  assert {
    condition     = length(var.repository.collaborators.teams) == 0
    error_message = "default collaborator teams should be empty"
  }
}

run "unit_test_collaborators_with_users_and_teams" {
  command = plan

  variables {
    is_test = true
    common  = var.defaults.common
    repository = {
      collaborators = {
        users = [
          {
            username   = "dev-user"
            permission = "push"
          }
        ]
        teams = [
          {
            slug       = "sre"
            permission = "admin"
          }
        ]
      }
    }
  }

  # Test custom collaborator users
  assert {
    condition     = length(var.repository.collaborators.users) == 1
    error_message = "collaborator users should have 1 entry"
  }

  assert {
    condition     = var.repository.collaborators.users[0].username == "dev-user"
    error_message = "collaborator username should be 'dev-user'"
  }

  assert {
    condition     = var.repository.collaborators.users[0].permission == "push"
    error_message = "collaborator permission should be 'push'"
  }

  # Test custom collaborator teams
  assert {
    condition     = length(var.repository.collaborators.teams) == 1
    error_message = "collaborator teams should have 1 entry"
  }

  assert {
    condition     = var.repository.collaborators.teams[0].slug == "sre"
    error_message = "collaborator team slug should be 'sre'"
  }

  assert {
    condition     = var.repository.collaborators.teams[0].permission == "admin"
    error_message = "collaborator team permission should be 'admin'"
  }
}

# This test validates the is_organization_repo variable

run "unit_test_is_organization_repo_default" {
  command = plan

  variables {
    is_test = true
    common  = var.defaults.common
  }

  # Test default is_organization_repo
  assert {
    condition     = var.is_organization_repo == false
    error_message = "is_organization_repo should default to false"
  }
}

# This test validates is_owner default

run "unit_test_is_owner_default_false" {
  command = plan

  variables {
    is_test = true
    common  = var.defaults.common
  }

  assert {
    condition     = var.is_owner == false
    error_message = "is_owner should default to false"
  }
}

# This test validates phase-based settings for IN_ACTIVE_DEVELOPMENT

run "unit_test_phase_in_active_development_allows_auto_merge" {
  command = plan

  variables {
    is_test = true
    common = merge(var.defaults.common, {
      github = merge(var.defaults.common.github, {
        phase = "IN_ACTIVE_DEVELOPMENT"
      })
    })
  }

  # Test allow_auto_merge is true in IN_ACTIVE_DEVELOPMENT (delivery priority)
  assert {
    condition     = github_repository.this.allow_auto_merge == true
    error_message = "allow_auto_merge should be true in IN_ACTIVE_DEVELOPMENT phase"
  }

  # Test web_commit_signoff_required is false in IN_ACTIVE_DEVELOPMENT
  assert {
    condition     = github_repository.this.web_commit_signoff_required == false
    error_message = "web_commit_signoff_required should be false in IN_ACTIVE_DEVELOPMENT phase"
  }
}

# This test validates phase-based settings for MAINTENANCE

run "unit_test_phase_maintenance_strict_settings" {
  command = plan

  variables {
    is_test = true
    common = merge(var.defaults.common, {
      github = merge(var.defaults.common.github, {
        phase = "MAINTENANCE"
      })
    })
  }

  # Test allow_auto_merge is false in MAINTENANCE (strict review required)
  assert {
    condition     = github_repository.this.allow_auto_merge == false
    error_message = "allow_auto_merge should be false in MAINTENANCE phase"
  }

  # Test web_commit_signoff_required is true in MAINTENANCE
  assert {
    condition     = github_repository.this.web_commit_signoff_required == true
    error_message = "web_commit_signoff_required should be true in MAINTENANCE phase"
  }
}
