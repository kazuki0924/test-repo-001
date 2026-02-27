# This test validates default values and naming for AWS Config in variables_ops.tf

run "unit_test_config_default_values" {
  command = plan

  variables {
    is_test = true
    common  = var.defaults.common
  }

  # Test default recorder_name
  assert {
    condition     = var.config.recorder_name == "default"
    error_message = "config.recorder_name should default to 'default'"
  }

  # Test default all_supported
  assert {
    condition     = var.config.all_supported == true
    error_message = "config.all_supported should default to true"
  }

  # Test default include_global_resource_types
  assert {
    condition     = var.config.include_global_resource_types == true
    error_message = "config.include_global_resource_types should default to true"
  }

  # Test default delivery_channel_name
  assert {
    condition     = var.config.delivery_channel_name == "default"
    error_message = "config.delivery_channel_name should default to 'default'"
  }

  # Test default snapshot_delivery_frequency
  assert {
    condition     = var.config.snapshot_delivery_frequency == "TwentyFour_Hours"
    error_message = "config.snapshot_delivery_frequency should default to 'TwentyFour_Hours'"
  }
}

run "unit_test_config_s3_bucket_name_construction" {
  command = plan

  variables {
    is_test = true
    common  = var.defaults.common
  }

  # Test Config S3 bucket name construction
  assert {
    condition     = local.config_s3_bucket.name == "project-a-dev-s3-config-delete-me"
    error_message = "Config S3 bucket name should follow naming convention: prefix + resource_prefix + name_short + suffix"
  }
}

run "unit_test_config_iam_role_name_construction" {
  command = plan

  variables {
    is_test = true
    common  = var.defaults.common
  }

  # Test Config IAM role name construction
  assert {
    condition     = local.config_iam_role.name == "project-a-dev-iam-role-config-delete-me"
    error_message = "Config IAM role name should follow naming convention: prefix + resource_prefix + name_short + suffix"
  }
}

run "unit_test_config_s3_bucket_default_values" {
  command = plan

  variables {
    is_test = true
    common  = var.defaults.common
  }

  # Test default S3 bucket resource_prefix
  assert {
    condition     = var.config.s3_bucket.resource_prefix == "s3-"
    error_message = "config.s3_bucket.resource_prefix should default to 's3-'"
  }

  # Test default S3 bucket name_short
  assert {
    condition     = var.config.s3_bucket.name_short == "config"
    error_message = "config.s3_bucket.name_short should default to 'config'"
  }

  # Test default non-prod force_destroy
  assert {
    condition     = var.config.s3_bucket.force_destroy["non-prod"] == true
    error_message = "config.s3_bucket.force_destroy['non-prod'] should default to true"
  }

  # Test default prod force_destroy
  assert {
    condition     = var.config.s3_bucket.force_destroy["prod"] == false
    error_message = "config.s3_bucket.force_destroy['prod'] should default to false"
  }
}

run "unit_test_config_iam_role_default_values" {
  command = plan

  variables {
    is_test = true
    common  = var.defaults.common
  }

  # Test default IAM role resource_prefix
  assert {
    condition     = var.config.iam_role.resource_prefix == "iam-role-"
    error_message = "config.iam_role.resource_prefix should default to 'iam-role-'"
  }

  # Test default IAM role name_short
  assert {
    condition     = var.config.iam_role.name_short == "config"
    error_message = "config.iam_role.name_short should default to 'config'"
  }
}

run "unit_test_config_not_created_in_test" {
  command = plan

  variables {
    is_test = true
    common  = var.defaults.common
  }

  # Test Config recorder is not created when is_test is true
  assert {
    condition     = output.config_recorder_name == null
    error_message = "config_recorder_name output should be null when is_test is true"
  }

  # Test Config S3 bucket is not created when is_test is true
  assert {
    condition     = output.config_s3_bucket_name == null
    error_message = "config_s3_bucket_name output should be null when is_test is true"
  }

  # Test Config IAM role is not created when is_test is true
  assert {
    condition     = output.config_iam_role_arn == null
    error_message = "config_iam_role_arn output should be null when is_test is true"
  }
}

run "unit_test_config_policy_documents" {
  command = plan

  variables {
    is_test = true
    common  = var.defaults.common
  }

  # Test Config S3 bucket policy document is generated
  assert {
    condition     = data.aws_iam_policy_document.config_s3.json != ""
    error_message = "Config S3 bucket policy document should be generated"
  }

  # Test Config assume role policy document is generated
  assert {
    condition     = data.aws_iam_policy_document.config_assume_role.json != ""
    error_message = "Config assume role policy document should be generated"
  }

  # Test Config S3 delivery policy document is generated
  assert {
    condition     = data.aws_iam_policy_document.config_s3_delivery.json != ""
    error_message = "Config S3 delivery policy document should be generated"
  }
}
