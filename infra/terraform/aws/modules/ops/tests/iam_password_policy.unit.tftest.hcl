# This test validates default values for IAM password policy variable in variables_ops.tf

run "unit_test_iam_password_policy_default_values" {
  command = plan

  variables {
    is_test = true
    common  = var.defaults.common
  }

  # Test default minimum_password_length (CIS benchmark: 14)
  assert {
    condition     = var.iam_password_policy.minimum_password_length == 14
    error_message = "iam_password_policy.minimum_password_length should default to 14"
  }

  # Test default require_lowercase_characters
  assert {
    condition     = var.iam_password_policy.require_lowercase_characters == true
    error_message = "iam_password_policy.require_lowercase_characters should default to true"
  }

  # Test default require_uppercase_characters
  assert {
    condition     = var.iam_password_policy.require_uppercase_characters == true
    error_message = "iam_password_policy.require_uppercase_characters should default to true"
  }

  # Test default require_numbers
  assert {
    condition     = var.iam_password_policy.require_numbers == true
    error_message = "iam_password_policy.require_numbers should default to true"
  }

  # Test default require_symbols
  assert {
    condition     = var.iam_password_policy.require_symbols == true
    error_message = "iam_password_policy.require_symbols should default to true"
  }

  # Test default allow_users_to_change_password
  assert {
    condition     = var.iam_password_policy.allow_users_to_change_password == true
    error_message = "iam_password_policy.allow_users_to_change_password should default to true"
  }

  # Test default max_password_age (CIS benchmark: 90 days)
  assert {
    condition     = var.iam_password_policy.max_password_age == 90
    error_message = "iam_password_policy.max_password_age should default to 90"
  }

  # Test default password_reuse_prevention (CIS benchmark: 24)
  assert {
    condition     = var.iam_password_policy.password_reuse_prevention == 24
    error_message = "iam_password_policy.password_reuse_prevention should default to 24"
  }

  # Test default hard_expiry
  assert {
    condition     = var.iam_password_policy.hard_expiry == false
    error_message = "iam_password_policy.hard_expiry should default to false"
  }
}

run "unit_test_iam_password_policy_custom_values" {
  command = plan

  variables {
    is_test = true
    common  = var.defaults.common
    iam_password_policy = {
      minimum_password_length      = 20
      require_lowercase_characters = true
      require_uppercase_characters = true
      require_numbers              = true
      require_symbols              = true
      max_password_age             = 60
      password_reuse_prevention    = 12
      hard_expiry                  = true
    }
  }

  # Test custom minimum_password_length
  assert {
    condition     = var.iam_password_policy.minimum_password_length == 20
    error_message = "iam_password_policy.minimum_password_length should be 20"
  }

  # Test custom max_password_age
  assert {
    condition     = var.iam_password_policy.max_password_age == 60
    error_message = "iam_password_policy.max_password_age should be 60"
  }

  # Test custom password_reuse_prevention
  assert {
    condition     = var.iam_password_policy.password_reuse_prevention == 12
    error_message = "iam_password_policy.password_reuse_prevention should be 12"
  }

  # Test custom hard_expiry
  assert {
    condition     = var.iam_password_policy.hard_expiry == true
    error_message = "iam_password_policy.hard_expiry should be true"
  }
}

run "unit_test_iam_password_policy_not_created_in_test" {
  command = plan

  variables {
    is_test = true
    common  = var.defaults.common
  }

  # Test password policy is not created when is_test is true
  assert {
    condition     = output.iam_password_policy == null
    error_message = "iam_password_policy output should be null when is_test is true"
  }
}
