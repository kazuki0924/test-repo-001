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

# This test validates default values for the rulesets variable

run "unit_test_rulesets_default_values" {
  command = plan

  variables {
    is_test = true
    common  = var.defaults.common
  }

  # Test default branch_name_patterns disabled
  assert {
    condition     = var.rulesets.branch_name_patterns.enabled == false
    error_message = "rulesets.branch_name_patterns.enabled should default to false"
  }

  assert {
    condition     = var.rulesets.branch_name_patterns.operator == "regex"
    error_message = "rulesets.branch_name_patterns.operator should default to 'regex'"
  }

  assert {
    condition     = var.rulesets.branch_name_patterns.pattern == "^(fix/|feat/)"
    error_message = "rulesets.branch_name_patterns.pattern should default to '^(fix/|feat/)'"
  }

  # Test default semver_tag_patterns disabled
  assert {
    condition     = var.rulesets.semver_tag_patterns.enabled == false
    error_message = "rulesets.semver_tag_patterns.enabled should default to false"
  }

  assert {
    condition     = var.rulesets.semver_tag_patterns.name == "semver-tags"
    error_message = "rulesets.semver_tag_patterns.name should default to 'semver-tags'"
  }

  # Test default conventional_commits disabled
  assert {
    condition     = var.rulesets.conventional_commits.enabled == false
    error_message = "rulesets.conventional_commits.enabled should default to false"
  }

  assert {
    condition     = var.rulesets.conventional_commits.name == "conventionalcommit"
    error_message = "rulesets.conventional_commits.name should default to 'conventionalcommit'"
  }
}

run "unit_test_rulesets_branch_protection_default_values" {
  command = plan

  variables {
    is_test = true
    common  = var.defaults.common
  }

  # Test default branch_protection for dev (disabled by default)
  assert {
    condition     = var.rulesets.branch_protection.dev.enabled == false
    error_message = "rulesets.branch_protection.dev.enabled should default to false"
  }

  # Test default branch_protection for stg (enabled by default)
  assert {
    condition     = var.rulesets.branch_protection.stg.enabled == true
    error_message = "rulesets.branch_protection.stg.enabled should default to true"
  }

  # Test default branch_protection for prod (enabled by default)
  assert {
    condition     = var.rulesets.branch_protection.prod.enabled == true
    error_message = "rulesets.branch_protection.prod.enabled should default to true"
  }

  # Test default required_approving_review_count per environment
  assert {
    condition     = var.rulesets.branch_protection.dev.required_approving_review_count == 1
    error_message = "rulesets.branch_protection.dev.required_approving_review_count should default to 1"
  }

  assert {
    condition     = var.rulesets.branch_protection.stg.required_approving_review_count == 1
    error_message = "rulesets.branch_protection.stg.required_approving_review_count should default to 1"
  }

  assert {
    condition     = var.rulesets.branch_protection.prod.required_approving_review_count == 2
    error_message = "rulesets.branch_protection.prod.required_approving_review_count should default to 2"
  }

  # Test default required_deployments for prod
  assert {
    condition     = contains(var.rulesets.branch_protection.prod.required_deployments, "stg")
    error_message = "rulesets.branch_protection.prod.required_deployments should contain 'stg'"
  }

  # Test default required_deployments for other environments are empty
  assert {
    condition     = length(var.rulesets.branch_protection.dev.required_deployments) == 0
    error_message = "rulesets.branch_protection.dev.required_deployments should be empty"
  }

  assert {
    condition     = length(var.rulesets.branch_protection.stg.required_deployments) == 0
    error_message = "rulesets.branch_protection.stg.required_deployments should be empty"
  }
}

run "unit_test_rulesets_branch_protection_disabled_not_created" {
  command = plan

  variables {
    is_test = true
    common  = var.defaults.common
    rulesets = {
      branch_protection = {
        dev = {
          enabled = false
        }
        stg = {
          enabled = false
        }
        prod = {
          enabled = false
        }
      }
    }
  }

  # Test that no branch protection rulesets are created when all disabled
  assert {
    condition     = length(github_repository_ruleset.branch_protection) == 0
    error_message = "no branch protection rulesets should be created when all environments are disabled"
  }
}

run "unit_test_rulesets_branch_protection_not_created_in_active_development" {
  command = plan

  variables {
    is_test = true
    common = merge(var.defaults.common, {
      github = merge(var.defaults.common.github, {
        phase = "IN_ACTIVE_DEVELOPMENT"
      })
    })
    rulesets = {
      branch_protection = {
        dev = {
          enabled = true
        }
        stg = {
          enabled = true
        }
        prod = {
          enabled = true
        }
      }
    }
  }

  # Test that no branch protection rulesets are created in IN_ACTIVE_DEVELOPMENT phase (delivery priority)
  assert {
    condition     = length(github_repository_ruleset.branch_protection) == 0
    error_message = "no branch protection rulesets should be created in IN_ACTIVE_DEVELOPMENT phase"
  }
}

run "unit_test_rulesets_branch_protection_enabled_created_in_maintenance" {
  command = plan

  variables {
    is_test = true
    common = merge(var.defaults.common, {
      github = merge(var.defaults.common.github, {
        phase = "MAINTENANCE"
      })
    })
    rulesets = {
      branch_protection = {
        dev = {
          enabled = true
        }
        stg = {
          enabled = true
        }
        prod = {
          enabled = true
        }
      }
    }
  }

  # Test that branch protection rulesets are created for all enabled environments in MAINTENANCE phase
  assert {
    condition     = length(github_repository_ruleset.branch_protection) == 3
    error_message = "branch protection rulesets should be created for all 3 environments when enabled in MAINTENANCE phase"
  }
}

run "unit_test_rulesets_branch_protection_naming" {
  command = plan

  variables {
    is_test = true
    common = merge(var.defaults.common, {
      github = merge(var.defaults.common.github, {
        phase = "MAINTENANCE"
      })
    })
    rulesets = {
      branch_protection = {
        dev = {
          enabled = false
        }
        stg = {
          enabled = true
        }
      }
    }
  }

  # Test ruleset naming convention
  assert {
    condition     = github_repository_ruleset.branch_protection["stg"].name == "stg-branch-protection-rules"
    error_message = "branch protection ruleset name should follow '{environment}-branch-protection-rules' convention"
  }

  # Test ruleset target is branch
  assert {
    condition     = github_repository_ruleset.branch_protection["stg"].target == "branch"
    error_message = "branch protection ruleset target should be 'branch'"
  }

  # Test enforcement is active
  assert {
    condition     = github_repository_ruleset.branch_protection["stg"].enforcement == "active"
    error_message = "branch protection ruleset enforcement should be 'active'"
  }
}

run "unit_test_rulesets_branch_protection_default_status_checks" {
  command = plan

  variables {
    is_test = true
    common  = var.defaults.common
  }

  # Test default required_status_checks disabled for dev
  assert {
    condition     = var.rulesets.branch_protection.dev.required_status_checks.enabled == false
    error_message = "rulesets.branch_protection.dev.required_status_checks.enabled should default to false"
  }

  # Test default required_status_checks disabled for prod
  assert {
    condition     = var.rulesets.branch_protection.prod.required_status_checks.enabled == false
    error_message = "rulesets.branch_protection.prod.required_status_checks.enabled should default to false"
  }
}

# This test validates autolinks default values

run "unit_test_autolinks_default_values" {
  command = plan

  variables {
    is_test = true
    common  = var.defaults.common
  }

  # Test default autolinks
  assert {
    condition     = length(var.autolinks) == 1
    error_message = "autolinks should have 1 entry by default"
  }

  assert {
    condition     = var.autolinks[0].enabled == false
    error_message = "autolinks[0].enabled should default to false"
  }

  assert {
    condition     = var.autolinks[0].key_prefix == "TICKET-"
    error_message = "autolinks[0].key_prefix should default to 'TICKET-'"
  }

  # Test that autolink resource is not created when disabled
  assert {
    condition     = length(github_repository_autolink_reference.this) == 0
    error_message = "no autolink references should be created when disabled"
  }
}

run "unit_test_autolinks_enabled" {
  command = plan

  variables {
    is_test = true
    common  = var.defaults.common
    autolinks = [
      {
        enabled             = true
        key_prefix          = "PROJ-"
        target_url_template = "https://example.com/PROJ?query=<num>"
      }
    ]
  }

  # Test that autolink resource is created when enabled
  assert {
    condition     = length(github_repository_autolink_reference.this) == 1
    error_message = "autolink reference should be created when enabled"
  }
}

# This test validates issue_labels default values

run "unit_test_issue_labels_default_empty" {
  command = plan

  variables {
    is_test = true
    common  = var.defaults.common
  }

  # Test default issue_labels is empty
  assert {
    condition     = length(var.issue_labels) == 0
    error_message = "issue_labels should default to empty list"
  }
}

run "unit_test_issue_labels_custom" {
  command = plan

  variables {
    is_test = true
    common  = var.defaults.common
    issue_labels = [
      {
        name  = "bug"
        color = "FF0000"
      },
      {
        name        = "feat"
        color       = "00FF00"
        description = "New feat"
      }
    ]
  }

  # Test custom issue labels
  assert {
    condition     = length(var.issue_labels) == 2
    error_message = "issue_labels should have 2 entries"
  }

  assert {
    condition     = var.issue_labels[0].name == "bug"
    error_message = "first issue label name should be 'bug'"
  }

  assert {
    condition     = var.issue_labels[1].color == "00FF00"
    error_message = "second issue label color should be '00FF00'"
  }
}
