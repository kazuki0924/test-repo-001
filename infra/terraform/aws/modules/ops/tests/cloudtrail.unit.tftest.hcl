# This test validates default values and naming for CloudTrail in variables_ops.tf

run "unit_test_cloudtrail_default_values" {
  command = plan

  variables {
    is_test = true
    common  = var.defaults.common
  }

  # Test default resource_prefix
  assert {
    condition     = var.cloudtrail.resource_prefix == "cloudtrail-"
    error_message = "cloudtrail.resource_prefix should default to 'cloudtrail-'"
  }

  # Test default name_short
  assert {
    condition     = var.cloudtrail.name_short == "main"
    error_message = "cloudtrail.name_short should default to 'main'"
  }

  # Test default is_multi_region_trail (CIS benchmark: true)
  assert {
    condition     = var.cloudtrail.is_multi_region_trail == true
    error_message = "cloudtrail.is_multi_region_trail should default to true"
  }

  # Test default enable_log_file_validation
  assert {
    condition     = var.cloudtrail.enable_log_file_validation == true
    error_message = "cloudtrail.enable_log_file_validation should default to true"
  }

  # Test default include_global_service_events
  assert {
    condition     = var.cloudtrail.include_global_service_events == true
    error_message = "cloudtrail.include_global_service_events should default to true"
  }

  # Test default s3_key_prefix
  assert {
    condition     = var.cloudtrail.s3_key_prefix == "cloudtrail"
    error_message = "cloudtrail.s3_key_prefix should default to 'cloudtrail'"
  }
}

run "unit_test_cloudtrail_name_construction" {
  command = plan

  variables {
    is_test = true
    common  = var.defaults.common
  }

  # Test CloudTrail name construction
  assert {
    condition     = local.cloudtrail.name == "project-a-dev-cloudtrail-main-delete-me"
    error_message = "CloudTrail name should follow naming convention: prefix + resource_prefix + name_short + suffix"
  }

  # Test CloudTrail S3 bucket name construction
  assert {
    condition     = local.cloudtrail_s3_bucket.name == "project-a-dev-s3-cloudtrail-delete-me"
    error_message = "CloudTrail S3 bucket name should follow naming convention: prefix + resource_prefix + name_short + suffix"
  }
}

run "unit_test_cloudtrail_s3_bucket_default_values" {
  command = plan

  variables {
    is_test = true
    common  = var.defaults.common
  }

  # Test default S3 bucket resource_prefix
  assert {
    condition     = var.cloudtrail.s3_bucket.resource_prefix == "s3-"
    error_message = "cloudtrail.s3_bucket.resource_prefix should default to 's3-'"
  }

  # Test default S3 bucket name_short
  assert {
    condition     = var.cloudtrail.s3_bucket.name_short == "cloudtrail"
    error_message = "cloudtrail.s3_bucket.name_short should default to 'cloudtrail'"
  }

  # Test default non-prod force_destroy
  assert {
    condition     = var.cloudtrail.s3_bucket.force_destroy["non-prod"] == true
    error_message = "cloudtrail.s3_bucket.force_destroy['non-prod'] should default to true"
  }

  # Test default prod force_destroy
  assert {
    condition     = var.cloudtrail.s3_bucket.force_destroy["prod"] == false
    error_message = "cloudtrail.s3_bucket.force_destroy['prod'] should default to false"
  }
}

run "unit_test_cloudtrail_not_created_in_test" {
  command = plan

  variables {
    is_test = true
    common  = var.defaults.common
  }

  # Test CloudTrail is not created when is_test is true
  assert {
    condition     = output.cloudtrail_name == null
    error_message = "cloudtrail_name output should be null when is_test is true"
  }

  # Test CloudTrail ARN is null when is_test is true
  assert {
    condition     = output.cloudtrail_arn == null
    error_message = "cloudtrail_arn output should be null when is_test is true"
  }

  # Test CloudTrail S3 bucket is not created when is_test is true
  assert {
    condition     = output.cloudtrail_s3_bucket_name == null
    error_message = "cloudtrail_s3_bucket_name output should be null when is_test is true"
  }
}

run "unit_test_cloudtrail_use_name_short" {
  command = plan

  variables {
    is_test = true
    common  = var.defaults.common
    cloudtrail = {
      name_short                       = "main"
      use_name_short_for_resource_name = true
    }
  }

  # Test that name_short is used directly when use_name_short_for_resource_name is true
  assert {
    condition     = local.cloudtrail.name == "main"
    error_message = "CloudTrail name should be name_short directly when use_name_short_for_resource_name is true"
  }
}

run "unit_test_cloudtrail_s3_policy_document" {
  command = plan

  variables {
    is_test = true
    common  = var.defaults.common
  }

  # Test CloudTrail S3 bucket policy document is generated
  assert {
    condition     = data.aws_iam_policy_document.cloudtrail_s3.json != ""
    error_message = "CloudTrail S3 bucket policy document should be generated"
  }
}
