# This test validates default values and naming for IAM MFA enforcement in variables_ops.tf

run "unit_test_iam_mfa_default_values" {
  command = plan

  variables {
    is_test = true
    common  = var.defaults.common
  }

  # Test default resource_prefix
  assert {
    condition     = var.iam_mfa.resource_prefix == "iam-group-"
    error_message = "iam_mfa.resource_prefix should default to 'iam-group-'"
  }

  # Test default name_short
  assert {
    condition     = var.iam_mfa.name_short == "mfa-enforced"
    error_message = "iam_mfa.name_short should default to 'mfa-enforced'"
  }

  # Test default use_name_short_for_resource_name
  assert {
    condition     = var.iam_mfa.use_name_short_for_resource_name == false
    error_message = "iam_mfa.use_name_short_for_resource_name should default to false"
  }
}

run "unit_test_iam_mfa_name_construction" {
  command = plan

  variables {
    is_test = true
    common  = var.defaults.common
  }

  # Test name construction with default resource_prefix
  assert {
    condition     = local.iam_mfa.group_name == "project-a-dev-iam-group-mfa-enforced-delete-me"
    error_message = "IAM MFA group name should follow naming convention: prefix + resource_prefix + name_short + suffix"
  }
}

run "unit_test_iam_mfa_use_name_short_for_resource_name" {
  command = plan

  variables {
    is_test = true
    common  = var.defaults.common
    iam_mfa = {
      name_short                       = "mfa-enforced"
      use_name_short_for_resource_name = true
    }
  }

  # Test that name_short is used directly when use_name_short_for_resource_name is true
  assert {
    condition     = local.iam_mfa.group_name == "mfa-enforced"
    error_message = "IAM MFA group name should be name_short directly when use_name_short_for_resource_name is true"
  }
}

run "unit_test_iam_mfa_not_created_in_test" {
  command = plan

  variables {
    is_test = true
    common  = var.defaults.common
  }

  # Test MFA group is not created when is_test is true
  assert {
    condition     = output.iam_mfa_group_name == null
    error_message = "iam_mfa_group_name output should be null when is_test is true"
  }

  # Test MFA group ARN is null when is_test is true
  assert {
    condition     = output.iam_mfa_group_arn == null
    error_message = "iam_mfa_group_arn output should be null when is_test is true"
  }
}

run "unit_test_iam_mfa_policy_document" {
  command = plan

  variables {
    is_test = true
    common  = var.defaults.common
  }

  # Test MFA enforcement policy document is generated
  assert {
    condition     = data.aws_iam_policy_document.mfa_enforcement.json != ""
    error_message = "MFA enforcement policy document should be generated"
  }
}
