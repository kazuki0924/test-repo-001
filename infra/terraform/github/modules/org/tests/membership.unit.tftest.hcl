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

# This test validates membership resource creation with members

run "unit_test_membership_no_members_by_default" {
  command = plan

  variables {
    is_test = true
    common  = var.defaults.common
  }

  # Test that no member memberships are created when members map is empty
  assert {
    condition     = length(github_membership.member) == 0
    error_message = "no member memberships should be created when members map is empty"
  }

  # Test that no admin memberships are created when admins map is empty
  assert {
    condition     = length(github_membership.admin) == 0
    error_message = "no admin memberships should be created when admins map is empty"
  }
}

run "unit_test_membership_with_members" {
  command = plan

  variables {
    is_test = true
    common  = var.defaults.common
    organization = {
      members = {
        memberships = {
          members = {
            user1 = {
              username = "member-user-1"
            }
            user2 = {
              username = "member-user-2"
            }
          }
        }
      }
    }
  }

  # Test that member memberships are created
  assert {
    condition     = length(github_membership.member) == 2
    error_message = "should create 2 member memberships"
  }

  # Test member role
  assert {
    condition     = github_membership.member["user1"].role == "member"
    error_message = "member role should be 'member'"
  }

  assert {
    condition     = github_membership.member["user1"].username == "member-user-1"
    error_message = "member username should be 'member-user-1'"
  }

  # Test downgrade_on_destroy
  assert {
    condition     = github_membership.member["user1"].downgrade_on_destroy == false
    error_message = "member downgrade_on_destroy should be false"
  }
}

run "unit_test_membership_with_admins" {
  command = plan

  variables {
    is_test = true
    common  = var.defaults.common
    organization = {
      members = {
        memberships = {
          admins = {
            admin1 = {
              username = "admin-user-1"
            }
          }
        }
      }
    }
  }

  # Test that admin memberships are created
  assert {
    condition     = length(github_membership.admin) == 1
    error_message = "should create 1 admin membership"
  }

  # Test admin role
  assert {
    condition     = github_membership.admin["admin1"].role == "admin"
    error_message = "admin role should be 'admin'"
  }

  assert {
    condition     = github_membership.admin["admin1"].username == "admin-user-1"
    error_message = "admin username should be 'admin-user-1'"
  }

  # Test downgrade_on_destroy
  assert {
    condition     = github_membership.admin["admin1"].downgrade_on_destroy == false
    error_message = "admin downgrade_on_destroy should be false"
  }
}

run "unit_test_membership_mixed_members_and_admins" {
  command = plan

  variables {
    is_test = true
    common  = var.defaults.common
    organization = {
      members = {
        memberships = {
          members = {
            dev1 = {
              username = "developer-1"
            }
            dev2 = {
              username = "developer-2"
            }
            dev3 = {
              username = "developer-3"
            }
          }
          admins = {
            admin1 = {
              username = "org-owner-1"
            }
            admin2 = {
              username = "org-owner-2"
            }
          }
        }
      }
    }
  }

  # Test that correct number of each type is created
  assert {
    condition     = length(github_membership.member) == 3
    error_message = "should create 3 member memberships"
  }

  assert {
    condition     = length(github_membership.admin) == 2
    error_message = "should create 2 admin memberships"
  }
}
