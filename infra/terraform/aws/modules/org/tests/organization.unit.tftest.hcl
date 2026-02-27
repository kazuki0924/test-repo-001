# This test validates default values for Organizations variable in variables_org.tf

run "unit_test_organizations_default_values" {
  command = plan

  variables {
    is_test = true
    common  = var.defaults.common
  }

  # Test default feature_set
  assert {
    condition     = var.organizations.feature_set == "ALL"
    error_message = "feature_set should default to 'ALL'"
  }

  # Test default aws_service_access_principals
  assert {
    condition     = contains(var.organizations.aws_service_access_principals, "sso.amazonaws.com")
    error_message = "aws_service_access_principals should contain 'sso.amazonaws.com'"
  }

  # Test default enabled_policy_types
  assert {
    condition     = contains(var.organizations.enabled_policy_types, "SERVICE_CONTROL_POLICY")
    error_message = "enabled_policy_types should contain 'SERVICE_CONTROL_POLICY'"
  }

  # Test that organization resource is not created in test mode (count = 0)
  assert {
    condition     = length(aws_organizations_organization.this) == 0
    error_message = "organization should not be created when is_test is true"
  }
}

# This test validates default values and naming for Organizational Units variable in variables_org.tf

run "unit_test_organizational_units_default_values" {
  command = plan

  variables {
    is_test = true
    common  = var.defaults.common
  }

  # Test default units list has one example entry
  assert {
    condition     = length(var.organizational_units.units) == 1
    error_message = "units should default to a list with one example entry"
  }

  # Test default unit name_short
  assert {
    condition     = var.organizational_units.units[0].name_short == "product-a"
    error_message = "default unit name_short should be 'product-a'"
  }
}

run "unit_test_organizational_units_name_construction" {
  command = plan

  variables {
    is_test = true
    common  = var.defaults.common
    organizational_units = {
      units = [
        {
          name_short = "project-a"
        }
      ]
    }
  }

  # Test name construction with default resource_prefix
  assert {
    condition     = local.organizational_units[0].name == "project-a-dev-ou-project-a-delete-me"
    error_message = "OU name should follow naming convention: prefix + resource_prefix + name_short + suffix"
  }

  # Test default resource_prefix
  assert {
    condition     = local.organizational_units[0].resource_prefix == "ou-"
    error_message = "resource_prefix should default to 'ou-'"
  }

  # Test name_short is preserved
  assert {
    condition     = local.organizational_units[0].name_short == "project-a"
    error_message = "name_short should be preserved as 'project-a'"
  }
}

run "unit_test_organizational_units_custom_prefix" {
  command = plan

  variables {
    is_test = true
    common  = var.defaults.common
    organizational_units = {
      units = [
        {
          resource_prefix = "unit-"
          name_short      = "custom-ou"
        }
      ]
    }
  }

  # Test custom resource_prefix
  assert {
    condition     = local.organizational_units[0].name == "project-a-dev-unit-custom-ou-delete-me"
    error_message = "OU name should use custom resource_prefix"
  }
}

run "unit_test_organizational_units_use_name_short_for_resource_name" {
  command = plan

  variables {
    is_test = true
    common  = var.defaults.common
    organizational_units = {
      units = [
        {
          name_short                       = "project-a"
          use_name_short_for_resource_name = true
        }
      ]
    }
  }

  # Test that name_short is used directly as resource name when use_name_short_for_resource_name is true
  assert {
    condition     = local.organizational_units[0].name == "project-a"
    error_message = "OU name should be name_short directly when use_name_short_for_resource_name is true"
  }

  # Test default use_name_short_for_resource_name is preserved
  assert {
    condition     = local.organizational_units[0].use_name_short_for_resource_name == true
    error_message = "use_name_short_for_resource_name should be true"
  }
}

run "unit_test_organizational_units_use_name_short_default_false" {
  command = plan

  variables {
    is_test = true
    common  = var.defaults.common
    organizational_units = {
      units = [
        {
          name_short = "project-a"
        }
      ]
    }
  }

  # Test that use_name_short_for_resource_name defaults to false
  assert {
    condition     = local.organizational_units[0].use_name_short_for_resource_name == false
    error_message = "use_name_short_for_resource_name should default to false"
  }

  # Test that full naming convention is used when use_name_short_for_resource_name is false (default)
  assert {
    condition     = local.organizational_units[0].name == "project-a-dev-ou-project-a-delete-me"
    error_message = "OU name should follow full naming convention when use_name_short_for_resource_name is false"
  }
}

# This test validates default values and naming for Account variable in variables_org.tf

run "unit_test_account_default_values" {
  command = plan

  variables {
    is_test = true
    common  = var.defaults.common
  }

  # Test default accounts list has three example entries
  assert {
    condition     = length(var.account.accounts) == 3
    error_message = "accounts should default to a list with three example entries"
  }

  # Test that locals are constructed from defaults
  assert {
    condition     = length(local.accounts) == 3
    error_message = "accounts local should have three entries from defaults"
  }

  # Test account_ids output is empty when is_test is true (no resources created)
  assert {
    condition     = length(output.account_ids) == 0
    error_message = "account_ids output should be empty when is_test is true"
  }
}

run "unit_test_account_name_construction" {
  command = plan

  variables {
    is_test = true
    common  = var.defaults.common
    account = {
      accounts = [
        {
          name_short = "project-a-dev"
          email      = "aws+project-a-dev@example.com"
        }
      ]
    }
  }

  # Test name construction with default resource_prefix
  assert {
    condition     = local.accounts[0].name == "project-a-dev-account-project-a-dev-delete-me"
    error_message = "Account name should follow naming convention: prefix + resource_prefix + name_short + suffix"
  }

  # Test default resource_prefix
  assert {
    condition     = local.accounts[0].resource_prefix == "account-"
    error_message = "resource_prefix should default to 'account-'"
  }

  # Test name_short is preserved
  assert {
    condition     = local.accounts[0].name_short == "project-a-dev"
    error_message = "name_short should be preserved as 'project-a-dev'"
  }

  # Test email is preserved
  assert {
    condition     = local.accounts[0].email == "aws+project-a-dev@example.com"
    error_message = "email should be preserved"
  }
}

run "unit_test_account_use_name_short_for_resource_name" {
  command = plan

  variables {
    is_test = true
    common  = var.defaults.common
    account = {
      accounts = [
        {
          name_short                       = "project-a-dev"
          use_name_short_for_resource_name = true
          email                            = "aws+project-a-dev@example.com"
        }
      ]
    }
  }

  # Test that name_short is used directly as resource name when use_name_short_for_resource_name is true
  assert {
    condition     = local.accounts[0].name == "project-a-dev"
    error_message = "Account name should be name_short directly when use_name_short_for_resource_name is true"
  }

  # Test use_name_short_for_resource_name is preserved
  assert {
    condition     = local.accounts[0].use_name_short_for_resource_name == true
    error_message = "use_name_short_for_resource_name should be true"
  }
}

run "unit_test_account_use_name_short_default_false" {
  command = plan

  variables {
    is_test = true
    common  = var.defaults.common
    account = {
      accounts = [
        {
          name_short = "project-a-dev"
          email      = "aws+project-a-dev@example.com"
        }
      ]
    }
  }

  # Test that use_name_short_for_resource_name defaults to false
  assert {
    condition     = local.accounts[0].use_name_short_for_resource_name == false
    error_message = "use_name_short_for_resource_name should default to false"
  }
}

run "unit_test_account_default_close_on_deletion" {
  command = plan

  variables {
    is_test = true
    common  = var.defaults.common
    account = {
      accounts = [
        {
          name_short = "test-account"
          email      = "aws+test@example.com"
        }
      ]
    }
  }

  # Test default non-prod close_on_deletion
  assert {
    condition     = local.accounts[0].close_on_deletion["non-prod"] == true
    error_message = "close_on_deletion.non-prod should default to true"
  }

  # Test default prod close_on_deletion
  assert {
    condition     = local.accounts[0].close_on_deletion["prod"] == false
    error_message = "close_on_deletion.prod should default to false"
  }
}

run "unit_test_account_default_iam_billing" {
  command = plan

  variables {
    is_test = true
    common  = var.defaults.common
    account = {
      accounts = [
        {
          name_short = "test-account"
          email      = "aws+test@example.com"
        }
      ]
    }
  }

  # Test default iam_user_access_to_billing
  assert {
    condition     = local.accounts[0].iam_user_access_to_billing == "ALLOW"
    error_message = "iam_user_access_to_billing should default to 'ALLOW'"
  }

  # Test default ou_name_short is null
  assert {
    condition     = local.accounts[0].ou_name_short == null
    error_message = "ou_name_short should default to null"
  }

  # Test default role_name
  assert {
    condition     = local.accounts[0].role_name == "OrganizationAccountAccessRole"
    error_message = "role_name should default to 'OrganizationAccountAccessRole'"
  }
}

run "unit_test_account_default_timeouts" {
  command = plan

  variables {
    is_test = true
    common  = var.defaults.common
    account = {
      accounts = [
        {
          name_short = "test-account"
          email      = "aws+test@example.com"
        }
      ]
    }
  }

  # Test default non-prod timeouts
  assert {
    condition     = local.accounts[0].timeouts["non-prod"].create == "10m"
    error_message = "timeouts['non-prod'].create should default to '10m'"
  }

  assert {
    condition     = local.accounts[0].timeouts["non-prod"].update == "10m"
    error_message = "timeouts['non-prod'].update should default to '10m'"
  }

  assert {
    condition     = local.accounts[0].timeouts["non-prod"].delete == "10m"
    error_message = "timeouts['non-prod'].delete should default to '10m'"
  }

  # Test default prod timeouts
  assert {
    condition     = local.accounts[0].timeouts["prod"].create == "60m"
    error_message = "timeouts['prod'].create should default to '60m'"
  }

  assert {
    condition     = local.accounts[0].timeouts["prod"].update == "60m"
    error_message = "timeouts['prod'].update should default to '60m'"
  }

  assert {
    condition     = local.accounts[0].timeouts["prod"].delete == "60m"
    error_message = "timeouts['prod'].delete should default to '60m'"
  }
}

run "unit_test_account_multiple_accounts" {
  command = plan

  variables {
    is_test = true
    common  = var.defaults.common
    account = {
      accounts = [
        {
          name_short    = "project-a-dev"
          email         = "aws+project-a-dev@example.com"
          ou_name_short = "project-a"
        },
        {
          name_short    = "project-a-stg"
          email         = "aws+project-a-stg@example.com"
          ou_name_short = "project-a"
        },
        {
          name_short    = "project-a-prod"
          email         = "aws+project-a-prod@example.com"
          ou_name_short = "project-a"
        }
      ]
    }
  }

  # Test that all 3 accounts are constructed
  assert {
    condition     = length(local.accounts) == 3
    error_message = "Should have 3 accounts configured"
  }

  # Test naming for each account
  assert {
    condition     = local.accounts[index(local.accounts[*].name_short, "project-a-dev")].name == "project-a-dev-account-project-a-dev-delete-me"
    error_message = "project-a-dev name should follow naming convention"
  }

  assert {
    condition     = local.accounts[index(local.accounts[*].name_short, "project-a-stg")].name == "project-a-dev-account-project-a-stg-delete-me"
    error_message = "project-a-stg name should follow naming convention"
  }

  assert {
    condition     = local.accounts[index(local.accounts[*].name_short, "project-a-prod")].name == "project-a-dev-account-project-a-prod-delete-me"
    error_message = "project-a-prod name should follow naming convention"
  }

  # Test that all accounts reference the same OU
  assert {
    condition = alltrue([
      for acct in local.accounts : acct.ou_name_short == "project-a"
    ])
    error_message = "All accounts should reference ou_name_short 'project-a'"
  }
}

# This test validates default values for IAM admin user variable in variables_org.tf

run "unit_test_iam_admin_user_default_values" {
  command = plan

  variables {
    is_test = true
    common  = var.defaults.common
  }

  # Test default name_short
  assert {
    condition     = var.iam_admin_user.name_short == "aws-admin"
    error_message = "iam_admin_user.name_short should default to 'aws-admin'"
  }

  # Test default resource_prefix
  assert {
    condition     = var.iam_admin_user.resource_prefix == "iam-user-"
    error_message = "iam_admin_user.resource_prefix should default to 'iam-user-'"
  }

  # Test default policy_arns contains AdministratorAccess
  assert {
    condition     = contains(var.iam_admin_user.policy_arns, "arn:aws:iam::aws:policy/AdministratorAccess")
    error_message = "iam_admin_user.policy_arns should contain AdministratorAccess"
  }

  # Test default login_profile.password_length
  assert {
    condition     = var.iam_admin_user.login_profile.password_length == 32
    error_message = "iam_admin_user.login_profile.password_length should default to 32"
  }

  # Test default login_profile.password_reset_required
  assert {
    condition     = var.iam_admin_user.login_profile.password_reset_required == true
    error_message = "iam_admin_user.login_profile.password_reset_required should default to true"
  }
}

run "unit_test_iam_admin_user_name_construction" {
  command = plan

  variables {
    is_test = true
    common  = var.defaults.common
  }

  # Test name construction with default resource_prefix
  assert {
    condition     = local.iam_admin_user.name == "project-a-dev-iam-user-aws-admin-delete-me"
    error_message = "IAM admin user name should follow naming convention: prefix + resource_prefix + name_short + suffix"
  }
}

run "unit_test_iam_admin_user_custom_name" {
  command = plan

  variables {
    is_test = true
    common  = var.defaults.common
    iam_admin_user = {
      name_short = "custom-admin"
    }
  }

  # Test custom name_short
  assert {
    condition     = local.iam_admin_user.name == "project-a-dev-iam-user-custom-admin-delete-me"
    error_message = "IAM admin user name should use custom name_short"
  }
}

run "unit_test_iam_admin_user_use_name_short_for_resource_name" {
  command = plan

  variables {
    is_test = true
    common  = var.defaults.common
    iam_admin_user = {
      name_short                       = "aws-admin"
      use_name_short_for_resource_name = true
    }
  }

  # Test that name_short is used directly as resource name when use_name_short_for_resource_name is true
  assert {
    condition     = local.iam_admin_user.name == "aws-admin"
    error_message = "IAM admin user name should be name_short directly when use_name_short_for_resource_name is true"
  }
}

run "unit_test_iam_admin_user_use_name_short_default_false" {
  command = plan

  variables {
    is_test = true
    common  = var.defaults.common
  }

  # Test that use_name_short_for_resource_name defaults to false
  assert {
    condition     = var.iam_admin_user.use_name_short_for_resource_name == false
    error_message = "iam_admin_user.use_name_short_for_resource_name should default to false"
  }
}

run "unit_test_iam_admin_user_custom_login_profile" {
  command = plan

  variables {
    is_test = true
    common  = var.defaults.common
    iam_admin_user = {
      login_profile = {
        password_length         = 64
        password_reset_required = false
      }
    }
  }

  # Test custom password_length
  assert {
    condition     = var.iam_admin_user.login_profile.password_length == 64
    error_message = "iam_admin_user.login_profile.password_length should be 64"
  }

  # Test custom password_reset_required
  assert {
    condition     = var.iam_admin_user.login_profile.password_reset_required == false
    error_message = "iam_admin_user.login_profile.password_reset_required should be false"
  }
}

run "unit_test_iam_admin_user_not_created_in_test" {
  command = plan

  variables {
    is_test = true
    common  = var.defaults.common
  }

  # Test IAM user is not created when is_test is true
  assert {
    condition     = output.iam_admin_user_name == null
    error_message = "iam_admin_user_name output should be null when is_test is true"
  }

  # Test IAM user password is not available when is_test is true
  assert {
    condition     = output.iam_admin_user_password == null
    error_message = "iam_admin_user_password output should be null when is_test is true"
  }
}

run "unit_test_console_login_url_format" {
  command = plan

  variables {
    is_test = true
    common  = var.defaults.common
  }

  # Test console login URL follows the expected fallback format when no IAM user is created (is_test = true)
  assert {
    condition     = can(regex("^https://[0-9]+\\.signin\\.aws\\.amazon\\.com/console$", output.console_login_url))
    error_message = "console_login_url should follow the fallback format: https://<account_id>.signin.aws.amazon.com/console when no IAM user exists"
  }
}

# This test validates default values for delegated_administrators variable in variables_org.tf

run "unit_test_delegated_administrators_default_values" {
  command = plan

  variables {
    is_test = true
    common  = var.defaults.common
  }

  # Test default administrators list is empty
  assert {
    condition     = length(var.delegated_administrators.administrators) == 0
    error_message = "delegated_administrators.administrators should default to empty list"
  }

  # Test delegated administrator resource is not created when is_test is true
  assert {
    condition     = length(aws_organizations_delegated_administrator.this) == 0
    error_message = "delegated administrator should not be created when is_test is true"
  }
}

run "unit_test_delegated_administrators_with_sso" {
  command = plan

  variables {
    is_test = true
    common  = var.defaults.common
    delegated_administrators = {
      administrators = [
        {
          account_name_short = "platform"
          service_principal  = "sso.amazonaws.com"
        }
      ]
    }
  }

  # Test administrators list has one entry
  assert {
    condition     = length(var.delegated_administrators.administrators) == 1
    error_message = "delegated_administrators.administrators should have 1 entry"
  }

  # Test account_name_short is preserved
  assert {
    condition     = var.delegated_administrators.administrators[0].account_name_short == "platform"
    error_message = "account_name_short should be 'platform'"
  }

  # Test service_principal is preserved
  assert {
    condition     = var.delegated_administrators.administrators[0].service_principal == "sso.amazonaws.com"
    error_message = "service_principal should be 'sso.amazonaws.com'"
  }

  # Test delegated administrator output is empty when is_test is true (no resources created)
  assert {
    condition     = length(output.delegated_administrators) == 0
    error_message = "delegated_administrators output should be empty when is_test is true"
  }
}

run "unit_test_delegated_administrators_multiple_services" {
  command = plan

  variables {
    is_test = true
    common  = var.defaults.common
    delegated_administrators = {
      administrators = [
        {
          account_name_short = "platform"
          service_principal  = "sso.amazonaws.com"
        },
        {
          account_name_short = "platform"
          service_principal  = "securityhub.amazonaws.com"
        }
      ]
    }
  }

  # Test administrators list has two entries
  assert {
    condition     = length(var.delegated_administrators.administrators) == 2
    error_message = "delegated_administrators.administrators should have 2 entries"
  }

  # Test first entry
  assert {
    condition     = var.delegated_administrators.administrators[0].service_principal == "sso.amazonaws.com"
    error_message = "first service_principal should be 'sso.amazonaws.com'"
  }

  # Test second entry
  assert {
    condition     = var.delegated_administrators.administrators[1].service_principal == "securityhub.amazonaws.com"
    error_message = "second service_principal should be 'securityhub.amazonaws.com'"
  }
}

run "unit_test_switch_role_urls_empty_in_test" {
  command = plan

  variables {
    is_test = true
    common  = var.defaults.common
  }

  # Test switch role URLs are empty when no accounts are created
  assert {
    condition     = length(output.switch_role_urls) == 0
    error_message = "switch_role_urls output should be empty when no accounts are configured"
  }
}
