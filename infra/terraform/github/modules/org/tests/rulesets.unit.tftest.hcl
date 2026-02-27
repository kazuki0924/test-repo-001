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

# This test validates default values for the org_rulesets variable

run "unit_test_org_rulesets_default_values" {
  command = plan

  variables {
    is_test = true
    common  = var.defaults.common
  }

  # Test default branch_name_patterns disabled
  assert {
    condition     = var.org_rulesets.branch_name_patterns.enabled == false
    error_message = "org_rulesets.branch_name_patterns.enabled should default to false"
  }

  assert {
    condition     = var.org_rulesets.branch_name_patterns.name == "branch-name-patterns-git-feature-flow"
    error_message = "org_rulesets.branch_name_patterns.name should default to 'branch-name-patterns-git-feature-flow'"
  }

  assert {
    condition     = var.org_rulesets.branch_name_patterns.operator == "regex"
    error_message = "org_rulesets.branch_name_patterns.operator should default to 'regex'"
  }

  assert {
    condition     = var.org_rulesets.branch_name_patterns.pattern == "^(fix/|feat/)"
    error_message = "org_rulesets.branch_name_patterns.pattern should default to '^(fix/|feat/)'"
  }

  # Test default semver_tag_patterns disabled
  assert {
    condition     = var.org_rulesets.semver_tag_patterns.enabled == false
    error_message = "org_rulesets.semver_tag_patterns.enabled should default to false"
  }

  assert {
    condition     = var.org_rulesets.semver_tag_patterns.name == "semver-tags"
    error_message = "org_rulesets.semver_tag_patterns.name should default to 'semver-tags'"
  }

  assert {
    condition     = var.org_rulesets.semver_tag_patterns.operator == "regex"
    error_message = "org_rulesets.semver_tag_patterns.operator should default to 'regex'"
  }

  # Test default conventional_commits disabled
  assert {
    condition     = var.org_rulesets.conventional_commits.enabled == false
    error_message = "org_rulesets.conventional_commits.enabled should default to false"
  }

  assert {
    condition     = var.org_rulesets.conventional_commits.name == "conventionalcommit"
    error_message = "org_rulesets.conventional_commits.name should default to 'conventionalcommit'"
  }
}

run "unit_test_org_rulesets_all_disabled_no_resources" {
  command = plan

  variables {
    is_test = true
    common  = var.defaults.common
  }

  # Test no branch name pattern ruleset created when disabled
  assert {
    condition     = length(github_organization_ruleset.branch_name_patterns) == 0
    error_message = "no branch_name_patterns ruleset should be created when disabled"
  }

  # Test no tag name pattern ruleset created when disabled
  assert {
    condition     = length(github_organization_ruleset.tag_name_pattern) == 0
    error_message = "no tag_name_pattern ruleset should be created when disabled"
  }

  # Test no commit ruleset created when disabled
  assert {
    condition     = length(github_organization_ruleset.commit) == 0
    error_message = "no commit ruleset should be created when disabled"
  }
}

run "unit_test_org_rulesets_branch_name_patterns_evaluate_in_active_development" {
  command = plan

  variables {
    is_test = true
    common  = var.defaults.common
    org_rulesets = {
      branch_name_patterns = {
        enabled = true
      }
    }
  }

  # Test branch name patterns ruleset is created when enabled
  assert {
    condition     = length(github_organization_ruleset.branch_name_patterns) == 1
    error_message = "branch_name_patterns ruleset should be created when enabled"
  }

  # Test ruleset configuration
  assert {
    condition     = github_organization_ruleset.branch_name_patterns[0].name == "branch-name-patterns-git-feature-flow"
    error_message = "branch_name_patterns ruleset name should match variable"
  }

  assert {
    condition     = github_organization_ruleset.branch_name_patterns[0].target == "branch"
    error_message = "branch_name_patterns ruleset target should be 'branch'"
  }

  # IN_ACTIVE_DEVELOPMENT: enforcement is "evaluate" (non-blocking)
  assert {
    condition     = github_organization_ruleset.branch_name_patterns[0].enforcement == "evaluate"
    error_message = "branch_name_patterns ruleset enforcement should be 'evaluate' in IN_ACTIVE_DEVELOPMENT"
  }
}

run "unit_test_org_rulesets_branch_name_patterns_active_in_maintenance" {
  command = plan

  variables {
    is_test = true
    common = merge(var.defaults.common, {
      github = merge(var.defaults.common.github, {
        phase = "MAINTENANCE"
      })
    })
    org_rulesets = {
      branch_name_patterns = {
        enabled = true
      }
    }
  }

  # MAINTENANCE: enforcement is "active" (blocking)
  assert {
    condition     = github_organization_ruleset.branch_name_patterns[0].enforcement == "active"
    error_message = "branch_name_patterns ruleset enforcement should be 'active' in MAINTENANCE"
  }
}

run "unit_test_org_rulesets_semver_tag_patterns_enabled" {
  command = plan

  variables {
    is_test = true
    common  = var.defaults.common
    org_rulesets = {
      semver_tag_patterns = {
        enabled = true
      }
    }
  }

  # Test semver tag patterns ruleset is created when enabled
  assert {
    condition     = length(github_organization_ruleset.tag_name_pattern) == 1
    error_message = "tag_name_pattern ruleset should be created when enabled"
  }

  # Test ruleset target is tag
  assert {
    condition     = github_organization_ruleset.tag_name_pattern[0].target == "tag"
    error_message = "tag_name_pattern ruleset target should be 'tag'"
  }

  # IN_ACTIVE_DEVELOPMENT: enforcement is "evaluate" (non-blocking)
  assert {
    condition     = github_organization_ruleset.tag_name_pattern[0].enforcement == "evaluate"
    error_message = "tag_name_pattern ruleset enforcement should be 'evaluate' in IN_ACTIVE_DEVELOPMENT"
  }
}

run "unit_test_org_rulesets_conventional_commits_enabled" {
  command = plan

  variables {
    is_test = true
    common  = var.defaults.common
    org_rulesets = {
      conventional_commits = {
        enabled = true
      }
    }
  }

  # Test conventional commits ruleset is created when enabled
  assert {
    condition     = length(github_organization_ruleset.commit) == 1
    error_message = "commit ruleset should be created when enabled"
  }

  # Test ruleset target is branch (commit message rules apply to branches)
  assert {
    condition     = github_organization_ruleset.commit[0].target == "branch"
    error_message = "commit ruleset target should be 'branch'"
  }

  # IN_ACTIVE_DEVELOPMENT: enforcement is "evaluate" (non-blocking)
  assert {
    condition     = github_organization_ruleset.commit[0].enforcement == "evaluate"
    error_message = "commit ruleset enforcement should be 'evaluate' in IN_ACTIVE_DEVELOPMENT"
  }
}

run "unit_test_org_rulesets_all_enabled" {
  command = plan

  variables {
    is_test = true
    common  = var.defaults.common
    org_rulesets = {
      branch_name_patterns = {
        enabled = true
      }
      semver_tag_patterns = {
        enabled = true
      }
      conventional_commits = {
        enabled = true
      }
    }
  }

  # Test all rulesets are created when all enabled
  assert {
    condition     = length(github_organization_ruleset.branch_name_patterns) == 1
    error_message = "branch_name_patterns ruleset should be created"
  }

  assert {
    condition     = length(github_organization_ruleset.tag_name_pattern) == 1
    error_message = "tag_name_pattern ruleset should be created"
  }

  assert {
    condition     = length(github_organization_ruleset.commit) == 1
    error_message = "commit ruleset should be created"
  }
}

run "unit_test_org_rulesets_custom_pattern" {
  command = plan

  variables {
    is_test = true
    common  = var.defaults.common
    org_rulesets = {
      branch_name_patterns = {
        enabled  = true
        name     = "custom-branch-patterns"
        operator = "starts_with"
        pattern  = "release/"
      }
    }
  }

  # Test custom ruleset values
  assert {
    condition     = github_organization_ruleset.branch_name_patterns[0].name == "custom-branch-patterns"
    error_message = "branch_name_patterns ruleset name should be 'custom-branch-patterns'"
  }
}
