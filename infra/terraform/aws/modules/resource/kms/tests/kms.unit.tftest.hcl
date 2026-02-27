# Test default values for KMS variable in variables_aws.tf

run "unit_test_kms_variable_defaults" {
  command = plan

  variables {
    is_test = true
    common  = var.defaults.common
  }

  # Test default KMS key primary name_short
  assert {
    condition     = var.kms.keys[0].primary.name_short == "sops"
    error_message = "var.kms.keys[0].primary.name_short should default to 'sops'"
  }

  # Test default KMS key primary resource_prefix
  assert {
    condition     = var.kms.keys[0].primary.resource_prefix == "kms-"
    error_message = "var.kms.keys[0].primary.resource_prefix should default to 'kms-'"
  }

  # Test default KMS key replica resource_prefix
  assert {
    condition     = var.kms.keys[0].replica.resource_prefix == "kms-replica-"
    error_message = "var.kms.keys[0].replica.resource_prefix should default to 'kms-replica-'"
  }

  # Test default KMS key primary deletion_window_in_days for non-prod
  assert {
    condition     = var.kms.keys[0].primary.deletion_window_in_days.non-prod == 7
    error_message = "var.kms.keys[0].primary.deletion_window_in_days.non-prod should default to 7"
  }

  # Test default KMS key primary deletion_window_in_days for prod
  assert {
    condition     = var.kms.keys[0].primary.deletion_window_in_days.prod == 30
    error_message = "var.kms.keys[0].primary.deletion_window_in_days.prod should default to 30"
  }
}
