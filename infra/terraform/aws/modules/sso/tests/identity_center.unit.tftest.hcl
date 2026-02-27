# This test validates default values and naming for Identity Center variables in variables_sso.tf

run "unit_test_identity_center_default_values" {
  command = plan

  variables {
    is_test = true
    common  = var.defaults.common
  }

  # Test default portal_alias is null
  assert {
    condition     = var.identity_center.portal_alias == null
    error_message = "portal_alias should default to null"
  }

  # Test default sso_users list is empty
  assert {
    condition     = length(var.sso_users) == 0
    error_message = "sso_users should default to empty list"
  }

  # Test default groups (admin, project-a-admin)
  assert {
    condition     = length(var.identity_center.groups) == 2
    error_message = "groups should default to 2 entries (admin, project-a-admin)"
  }

  assert {
    condition     = var.identity_center.groups[0].name_short == "admin"
    error_message = "first default group name_short should be 'admin'"
  }

  assert {
    condition     = var.identity_center.groups[0].display_name == "Administrators"
    error_message = "first default group display_name should be 'Administrators'"
  }

  assert {
    condition     = var.identity_center.groups[1].name_short == "project-a-admin"
    error_message = "second default group name_short should be 'project-a-admin'"
  }

  assert {
    condition     = var.identity_center.groups[1].display_name == "Project A Administrators"
    error_message = "second default group display_name should be 'Project A Administrators'"
  }

  # Test default permission_sets (admin, project-a-admin)
  assert {
    condition     = length(var.identity_center.permission_sets) == 2
    error_message = "permission_sets should default to 2 entries (admin, project-a-admin)"
  }

  assert {
    condition     = var.identity_center.permission_sets[0].name_short == "admin"
    error_message = "first default permission set name_short should be 'admin'"
  }

  assert {
    condition     = var.identity_center.permission_sets[0].managed_policy_arns[0] == "arn:aws:iam::aws:policy/AdministratorAccess"
    error_message = "first default permission set should have AdministratorAccess policy"
  }

  assert {
    condition     = var.identity_center.permission_sets[1].name_short == "project-a-admin"
    error_message = "second default permission set name_short should be 'project-a-admin'"
  }

  assert {
    condition     = var.identity_center.permission_sets[1].managed_policy_arns[0] == "arn:aws:iam::aws:policy/AdministratorAccess"
    error_message = "second default permission set should have AdministratorAccess policy"
  }

  # Test default account_assignments (3 assignments using target_account_name_short)
  assert {
    condition     = length(var.identity_center.account_assignments) == 3
    error_message = "account_assignments should default to 3 entries"
  }

  assert {
    condition     = var.identity_center.account_assignments[0].permission_set_name_short == "admin"
    error_message = "first default assignment permission_set_name_short should be 'admin'"
  }

  assert {
    condition     = var.identity_center.account_assignments[0].target_account_name_short == "platform"
    error_message = "first default assignment should use target_account_name_short 'platform'"
  }

  assert {
    condition     = var.identity_center.account_assignments[1].target_account_name_short == "project-a-dev"
    error_message = "second default assignment should use target_account_name_short 'project-a-dev'"
  }

  assert {
    condition     = var.identity_center.account_assignments[2].permission_set_name_short == "project-a-admin"
    error_message = "third default assignment permission_set_name_short should be 'project-a-admin'"
  }

  assert {
    condition     = var.identity_center.account_assignments[2].target_account_name_short == "project-a-dev"
    error_message = "third default assignment should use target_account_name_short 'project-a-dev'"
  }

  # Test default org_account_ids has 2 entries (platform, project-a-dev)
  assert {
    condition     = length(var.org_account_ids) == 2
    error_message = "org_account_ids should default to 2 entries (platform, project-a-dev)"
  }

  # Test that identity center is not created in test mode
  assert {
    condition     = local.create_identity_center == false
    error_message = "create_identity_center should be false when is_test is true"
  }

  # Test default account_assignments resolution resolves target_account_name_short via org_account_ids
  assert {
    condition     = length(local.account_assignments) == 3
    error_message = "resolved account_assignments should have 3 entries from defaults"
  }

  assert {
    condition     = local.account_assignments[0].resolved_target_account_id == "123456789012"
    error_message = "first resolved assignment should have target_account_id '123456789012' (platform)"
  }

  assert {
    condition     = local.account_assignments[1].resolved_target_account_id == "234567890123"
    error_message = "second resolved assignment should have target_account_id '234567890123' (project-a-dev)"
  }

  assert {
    condition     = local.account_assignments[2].resolved_target_account_id == "234567890123"
    error_message = "third resolved assignment should have target_account_id '234567890123' (project-a-dev)"
  }

  # Test derived users list is empty when sso_users is empty
  assert {
    condition     = length(local.users) == 0
    error_message = "derived users should be empty when sso_users is empty"
  }
}

run "unit_test_identity_center_permission_set_name_construction" {
  command = plan

  variables {
    is_test = true
    common  = var.defaults.common
    identity_center = {
      permission_sets = [
        {
          name_short          = "admin"
          description         = "Administrator access"
          managed_policy_arns = ["arn:aws:iam::aws:policy/AdministratorAccess"]
        }
      ]
    }
  }

  # Test permission set name construction with default resource_prefix
  assert {
    condition     = local.permission_sets[0].name == "admin"
    error_message = "Permission set name should use name_short directly when use_name_short_for_resource_name is true (default)"
  }

  # Test default resource_prefix
  assert {
    condition     = local.permission_sets[0].resource_prefix == "sso-ps-"
    error_message = "resource_prefix should default to 'sso-ps-'"
  }

  # Test name_short is preserved
  assert {
    condition     = local.permission_sets[0].name_short == "admin"
    error_message = "name_short should be preserved as 'admin'"
  }

  # Test description is preserved
  assert {
    condition     = local.permission_sets[0].description == "Administrator access"
    error_message = "description should be preserved"
  }
}

run "unit_test_identity_center_permission_set_defaults" {
  command = plan

  variables {
    is_test = true
    common  = var.defaults.common
    identity_center = {
      permission_sets = [
        {
          name_short = "readonly"
        }
      ]
    }
  }

  # Test default description
  assert {
    condition     = local.permission_sets[0].description == ""
    error_message = "description should default to empty string"
  }

  # Test default session_duration
  assert {
    condition     = local.permission_sets[0].session_duration == "PT1H"
    error_message = "session_duration should default to 'PT1H'"
  }

  # Test default relay_state
  assert {
    condition     = local.permission_sets[0].relay_state == null
    error_message = "relay_state should default to null"
  }

  # Test default managed_policy_arns
  assert {
    condition     = length(local.permission_sets[0].managed_policy_arns) == 0
    error_message = "managed_policy_arns should default to empty list"
  }

  # Test default customer_managed_policies
  assert {
    condition     = length(local.permission_sets[0].customer_managed_policies) == 0
    error_message = "customer_managed_policies should default to empty list"
  }

  # Test default inline_policy
  assert {
    condition     = local.permission_sets[0].inline_policy == null
    error_message = "inline_policy should default to null"
  }

  # Test default permissions_boundary
  assert {
    condition     = local.permission_sets[0].permissions_boundary == null
    error_message = "permissions_boundary should default to null"
  }
}

run "unit_test_identity_center_permission_set_policy_fields" {
  command = plan

  variables {
    is_test = true
    common  = var.defaults.common
    identity_center = {
      permission_sets = [
        {
          name_short = "custom"
          customer_managed_policies = [
            {
              name = "MyCustomPolicy"
            },
            {
              name = "AnotherPolicy"
              path = "/custom/"
            }
          ]
          inline_policy = jsonencode({
            Version = "2012-10-17"
            Statement = [
              {
                Effect   = "Allow"
                Action   = ["s3:GetObject"]
                Resource = "*"
              }
            ]
          })
          permissions_boundary = {
            managed_policy_arn = "arn:aws:iam::aws:policy/PowerUserAccess"
          }
        }
      ]
    }
  }

  # Test customer_managed_policies values
  assert {
    condition     = length(local.permission_sets[0].customer_managed_policies) == 2
    error_message = "customer_managed_policies should have 2 entries"
  }

  assert {
    condition     = local.permission_sets[0].customer_managed_policies[0].name == "MyCustomPolicy"
    error_message = "first customer_managed_policy name should be 'MyCustomPolicy'"
  }

  assert {
    condition     = local.permission_sets[0].customer_managed_policies[0].path == "/"
    error_message = "customer_managed_policy path should default to '/'"
  }

  assert {
    condition     = local.permission_sets[0].customer_managed_policies[1].path == "/custom/"
    error_message = "customer_managed_policy path should be preserved as '/custom/'"
  }

  # Test inline_policy is preserved
  assert {
    condition     = local.permission_sets[0].inline_policy != null
    error_message = "inline_policy should not be null when specified"
  }

  # Test permissions_boundary values
  assert {
    condition     = local.permission_sets[0].permissions_boundary != null
    error_message = "permissions_boundary should not be null when specified"
  }

  assert {
    condition     = local.permission_sets[0].permissions_boundary.managed_policy_arn == "arn:aws:iam::aws:policy/PowerUserAccess"
    error_message = "permissions_boundary managed_policy_arn should be preserved"
  }

  assert {
    condition     = local.permission_sets[0].permissions_boundary.customer_managed_policy == null
    error_message = "permissions_boundary customer_managed_policy should default to null"
  }
}

run "unit_test_identity_center_permission_set_boundary_with_customer_policy" {
  command = plan

  variables {
    is_test = true
    common  = var.defaults.common
    identity_center = {
      permission_sets = [
        {
          name_short = "bounded"
          permissions_boundary = {
            customer_managed_policy = {
              name = "MyBoundaryPolicy"
              path = "/boundaries/"
            }
          }
        }
      ]
    }
  }

  # Test permissions_boundary with customer_managed_policy
  assert {
    condition     = local.permission_sets[0].permissions_boundary.managed_policy_arn == null
    error_message = "managed_policy_arn should be null when using customer_managed_policy"
  }

  assert {
    condition     = local.permission_sets[0].permissions_boundary.customer_managed_policy.name == "MyBoundaryPolicy"
    error_message = "customer_managed_policy name should be 'MyBoundaryPolicy'"
  }

  assert {
    condition     = local.permission_sets[0].permissions_boundary.customer_managed_policy.path == "/boundaries/"
    error_message = "customer_managed_policy path should be '/boundaries/'"
  }
}

run "unit_test_sso_users_derivation" {
  command = plan

  variables {
    is_test = true
    common  = var.defaults.common
    sso_users = [
      {
        name   = "John Smith"
        email  = "john-smith@example.com"
        groups = ["admin"]
      }
    ]
  }

  # Test name_short is derived from email (before @)
  assert {
    condition     = local.users[0].name_short == "john-smith"
    error_message = "name_short should be derived from email as 'john-smith'"
  }

  # Test user_name is email
  assert {
    condition     = local.users[0].user_name == "john-smith@example.com"
    error_message = "user_name should be the email address"
  }

  # Test display_name is name
  assert {
    condition     = local.users[0].display_name == "John Smith"
    error_message = "display_name should be the full name 'John Smith'"
  }

  # Test given_name is first word
  assert {
    condition     = local.users[0].given_name == "John"
    error_message = "given_name should be 'John'"
  }

  # Test family_name is remaining words
  assert {
    condition     = local.users[0].family_name == "Smith"
    error_message = "family_name should be 'Smith'"
  }

  # Test email is preserved
  assert {
    condition     = local.users[0].email == "john-smith@example.com"
    error_message = "email should be preserved as 'john-smith@example.com'"
  }

  # Test that user resource is not created in test mode (for_each will be empty)
  assert {
    condition     = local.create_identity_center == false
    error_message = "create_identity_center should be false when is_test is true"
  }
}

run "unit_test_sso_users_group_membership_derivation" {
  command = plan

  variables {
    is_test = true
    common  = var.defaults.common
    sso_users = [
      {
        name   = "John Smith"
        email  = "john-smith@example.com"
        groups = ["admin"]
      },
      {
        name   = "Jane Doe"
        email  = "jane-doe@example.com"
        groups = ["admin", "dev"]
      },
      {
        name  = "Bob Wilson"
        email = "bob-wilson@example.com"
      }
    ]
    identity_center = {
      groups = [
        {
          name_short   = "admin"
          display_name = "Administrators"
          description  = "Administrator group"
        },
        {
          name_short   = "dev"
          display_name = "Developers"
        }
      ]
    }
  }

  # Test 3 users are derived
  assert {
    condition     = length(local.users) == 3
    error_message = "should derive 3 users from sso_users"
  }

  # Test group_memberships are correctly inverted from user->groups
  # john-smith -> admin, jane-doe -> admin + dev = 3 memberships total
  assert {
    condition     = length(local.group_memberships) == 3
    error_message = "group_memberships should have 3 entries (admin-john-smith, admin-jane-doe, dev-jane-doe)"
  }

  assert {
    condition     = local.group_memberships[0].key == "admin-john-smith"
    error_message = "first membership key should be 'admin-john-smith'"
  }

  assert {
    condition     = local.group_memberships[0].group_name_short == "admin"
    error_message = "first membership group_name_short should be 'admin'"
  }

  assert {
    condition     = local.group_memberships[0].user_name_short == "john-smith"
    error_message = "first membership user_name_short should be 'john-smith'"
  }

  # Test group defaults (no member_user_name_shorts field)
  assert {
    condition     = var.identity_center.groups[1].description == ""
    error_message = "description should default to empty string"
  }

  # Test user with no groups has empty groups list
  assert {
    condition     = length(local.users[2].groups) == 0
    error_message = "user with no groups should have empty groups list"
  }
}

run "unit_test_identity_center_account_assignment_with_name_short" {
  command = plan

  variables {
    is_test = true
    common  = var.defaults.common
    org_account_ids = {
      "project-a-dev"  = "111111111111"
      "project-a-stg"  = "222222222222"
      "project-a-prod" = "333333333333"
    }
    identity_center = {
      account_assignments = [
        {
          permission_set_name_short = "admin"
          principal_type            = "GROUP"
          principal_name_short      = "administrators"
          target_account_name_short = "project-a-dev"
        },
        {
          permission_set_name_short = "readonly"
          principal_type            = "USER"
          principal_name_short      = "john-smith"
          target_account_name_short = "project-a-stg"
        },
        {
          permission_set_name_short = "dev"
          principal_name_short      = "developers"
          target_account_name_short = "project-a-prod"
        }
      ]
    }
  }

  # Test account_assignment values are preserved
  assert {
    condition     = var.identity_center.account_assignments[0].permission_set_name_short == "admin"
    error_message = "permission_set_name_short should be 'admin'"
  }

  assert {
    condition     = var.identity_center.account_assignments[0].principal_type == "GROUP"
    error_message = "principal_type should be 'GROUP'"
  }

  assert {
    condition     = var.identity_center.account_assignments[0].principal_name_short == "administrators"
    error_message = "principal_name_short should be 'administrators'"
  }

  # Test target_account_name_short is preserved
  assert {
    condition     = var.identity_center.account_assignments[0].target_account_name_short == "project-a-dev"
    error_message = "target_account_name_short should be 'project-a-dev'"
  }

  # Test target_account_id defaults to null when target_account_name_short is used
  assert {
    condition     = var.identity_center.account_assignments[0].target_account_id == null
    error_message = "target_account_id should be null when target_account_name_short is specified"
  }

  # Test resolved account ID from org_account_ids
  assert {
    condition     = local.account_assignments[0].resolved_target_account_id == "111111111111"
    error_message = "resolved_target_account_id should be '111111111111' for project-a-dev"
  }

  assert {
    condition     = local.account_assignments[1].resolved_target_account_id == "222222222222"
    error_message = "resolved_target_account_id should be '222222222222' for project-a-stg"
  }

  assert {
    condition     = local.account_assignments[2].resolved_target_account_id == "333333333333"
    error_message = "resolved_target_account_id should be '333333333333' for project-a-prod"
  }

  # Test USER type assignment
  assert {
    condition     = var.identity_center.account_assignments[1].principal_type == "USER"
    error_message = "principal_type should be 'USER'"
  }

  assert {
    condition     = var.identity_center.account_assignments[1].principal_name_short == "john-smith"
    error_message = "principal_name_short should be 'john-smith'"
  }

  # Test default principal_type is GROUP
  assert {
    condition     = var.identity_center.account_assignments[2].principal_type == "GROUP"
    error_message = "principal_type should default to 'GROUP'"
  }
}

run "unit_test_identity_center_account_assignment_with_direct_id" {
  command = plan

  variables {
    is_test = true
    common  = var.defaults.common
    identity_center = {
      account_assignments = [
        {
          permission_set_name_short = "admin"
          principal_type            = "GROUP"
          principal_name_short      = "administrators"
          target_account_id         = "123456789012"
        }
      ]
    }
  }

  # Test target_account_id is preserved when specified directly
  assert {
    condition     = var.identity_center.account_assignments[0].target_account_id == "123456789012"
    error_message = "target_account_id should be '123456789012'"
  }

  # Test target_account_name_short defaults to null when target_account_id is used
  assert {
    condition     = var.identity_center.account_assignments[0].target_account_name_short == null
    error_message = "target_account_name_short should be null when target_account_id is specified"
  }

  # Test resolved account ID uses target_account_id directly
  assert {
    condition     = local.account_assignments[0].resolved_target_account_id == "123456789012"
    error_message = "resolved_target_account_id should be '123456789012' when target_account_id is specified"
  }
}

run "unit_test_identity_center_prod_name_construction" {
  command = plan

  variables {
    is_test = true
    common = merge(
      var.defaults.common, {
        env    = "prod"
        prefix = "project-a-prod-"
        aws = {
          default_tags = {
            Env = "prod"
          }
        }
    })
    identity_center = {
      permission_sets = [
        {
          name_short = "admin"
        }
      ]
    }
  }

  # Test prod name construction
  assert {
    condition     = local.permission_sets[0].name == "admin"
    error_message = "Permission set name should use name_short directly when use_name_short_for_resource_name is true (default)"
  }
}

run "unit_test_identity_center_portal_alias" {
  command = plan

  variables {
    is_test = true
    common  = var.defaults.common
    identity_center = {
      portal_alias = "my-company"
    }
  }

  # Test portal_alias is preserved
  assert {
    condition     = var.identity_center.portal_alias == "my-company"
    error_message = "portal_alias should be 'my-company'"
  }
}

run "unit_test_identity_center_portal_alias_default_null" {
  command = plan

  variables {
    is_test         = true
    common          = var.defaults.common
    identity_center = {}
  }

  # Test portal_alias defaults to null when not specified
  assert {
    condition     = var.identity_center.portal_alias == null
    error_message = "portal_alias should default to null when not specified"
  }
}
