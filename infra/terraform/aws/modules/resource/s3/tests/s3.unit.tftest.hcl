# This test validates default values for S3 variable in variables_aws.tf

run "unit_test_s3_default_values" {
  command = plan

  variables {
    is_test = true
    common  = var.defaults.common
  }

  # Test default resource_prefix
  assert {
    condition     = var.s3.buckets[index(var.s3.buckets[*].name_short, "tfstate")].resource_prefix == "s3-"
    error_message = "resource_prefix should default to 's3-'"
  }

  # Test default usecase
  assert {
    condition     = var.s3.buckets[index(var.s3.buckets[*].name_short, "tfstate")].usecase == "tfstate"
    error_message = "usecase should default to 'tfstate'"
  }

  # Test default access_log prefix
  assert {
    condition     = var.s3.buckets[index(var.s3.buckets[*].name_short, "tfstate")].access_log.prefix == "access/bucket/tfstate"
    error_message = "access_log.prefix should default to 'access/bucket/tfstate'"
  }

  # Test default access_log bucket name_short
  assert {
    condition     = var.s3.buckets[index(var.s3.buckets[*].name_short, "tfstate")].access_log.bucket.name_short == "ops-log"
    error_message = "access_log.bucket.name_short should default to 'ops-log'"
  }

  # Test default access_log partition_date_source
  assert {
    condition     = var.s3.buckets[index(var.s3.buckets[*].name_short, "tfstate")].access_log.partition_date_source == "DeliveryTime"
    error_message = "partition_date_source should default to 'DeliveryTime'"
  }

  # Test default lifecycle expiration days (2 years = 731 days)
  assert {
    condition     = var.s3.buckets[index(var.s3.buckets[*].name_short, "tfstate")].access_log.lifecycle.expiration.days == 731
    error_message = "access_log.lifecycle.expiration.days should default to 731"
  }

  # Test default lifecycle expiration noncurrent_days
  assert {
    condition     = var.s3.buckets[index(var.s3.buckets[*].name_short, "tfstate")].access_log.lifecycle.expiration.noncurrent_days == 30
    error_message = "access_log.lifecycle.expiration.noncurrent_days should default to 30"
  }

  # Test default lifecycle delete days_after_initiation
  assert {
    condition     = var.s3.buckets[index(var.s3.buckets[*].name_short, "tfstate")].access_log.lifecycle.delete.days_after_initiation == 7
    error_message = "access_log.lifecycle.delete.days_after_initiation should default to 7"
  }

  # Test default object_ownership
  assert {
    condition     = var.s3.buckets[index(var.s3.buckets[*].name_short, "tfstate")].ownership.object_ownership == "BucketOwnerPreferred"
    error_message = "ownership.object_ownership should default to 'BucketOwnerPreferred'"
  }

  # Test default non-prod force_destroy
  assert {
    condition     = var.s3.buckets[index(var.s3.buckets[*].name_short, "tfstate")].force_destroy.non-prod == true
    error_message = "force_destroy.non-prod should default to true"
  }

  # Test default prod force_destroy
  assert {
    condition     = var.s3.buckets[index(var.s3.buckets[*].name_short, "tfstate")].force_destroy.prod == false
    error_message = "force_destroy.prod should default to false"
  }

  # Test default non-prod timeouts
  assert {
    condition     = var.s3.buckets[index(var.s3.buckets[*].name_short, "tfstate")].timeouts["non-prod"].create == "10m"
    error_message = "timeouts['non-prod'].create should default to '10m'"
  }

  assert {
    condition     = var.s3.buckets[index(var.s3.buckets[*].name_short, "tfstate")].timeouts["non-prod"].read == "10m"
    error_message = "timeouts['non-prod'].read should default to '10m'"
  }

  assert {
    condition     = var.s3.buckets[index(var.s3.buckets[*].name_short, "tfstate")].timeouts["non-prod"].update == "10m"
    error_message = "timeouts['non-prod'].update should default to '10m'"
  }

  assert {
    condition     = var.s3.buckets[index(var.s3.buckets[*].name_short, "tfstate")].timeouts["non-prod"].delete == "20m"
    error_message = "timeouts['non-prod'].delete should default to '20m'"
  }

  # Test default prod timeouts
  assert {
    condition     = var.s3.buckets[index(var.s3.buckets[*].name_short, "tfstate")].timeouts["prod"].create == "20m"
    error_message = "timeouts['prod'].create should default to '20m'"
  }

  assert {
    condition     = var.s3.buckets[index(var.s3.buckets[*].name_short, "tfstate")].timeouts["prod"].read == "20m"
    error_message = "timeouts['prod'].read should default to '20m'"
  }

  assert {
    condition     = var.s3.buckets[index(var.s3.buckets[*].name_short, "tfstate")].timeouts["prod"].update == "20m"
    error_message = "timeouts['prod'].update should default to '20m'"
  }

  assert {
    condition     = var.s3.buckets[index(var.s3.buckets[*].name_short, "tfstate")].timeouts["prod"].delete == "60m"
    error_message = "timeouts['prod'].delete should default to '60m'"
  }
}

# Test default policy_sets
run "unit_test_s3_policy_sets_default_values" {
  command = plan

  variables {
    is_test = true
    common  = var.defaults.common
  }

  # Test default policy_sets
  assert {
    condition     = contains(var.s3.policy_sets.default, "deny_outdated_tls")
    error_message = "policy_sets.default should contain 'deny_outdated_tls'"
  }

  assert {
    condition     = contains(var.s3.policy_sets.default, "deny_insecure_transport")
    error_message = "policy_sets.default should contain 'deny_insecure_transport'"
  }

  assert {
    condition     = contains(var.s3.policy_sets.default, "deny_unencrypted_object_uploads")
    error_message = "policy_sets.default should contain 'deny_unencrypted_object_uploads'"
  }

  assert {
    condition     = contains(var.s3.policy_sets.default, "deny_incorrect_encryption_headers")
    error_message = "policy_sets.default should contain 'deny_incorrect_encryption_headers'"
  }

  assert {
    condition     = contains(var.s3.policy_sets.default, "deny_incorrect_kms_key_sse")
    error_message = "policy_sets.default should contain 'deny_incorrect_kms_key_sse'"
  }

  assert {
    condition     = contains(var.s3.policy_sets.default, "allow_logging_s3_amazonaws_com")
    error_message = "policy_sets.default should contain 'allow_logging_s3_amazonaws_com'"
  }

  assert {
    condition     = contains(var.s3.policy_sets.default, "allow_delivery_logs_amazonaws_com")
    error_message = "policy_sets.default should contain 'allow_delivery_logs_amazonaws_com'"
  }

  # Test tfstate policy_sets
  assert {
    condition     = contains(var.s3.policy_sets.tfstate, "deny_outdated_tls")
    error_message = "policy_sets.tfstate should contain 'deny_outdated_tls'"
  }

  assert {
    condition     = contains(var.s3.policy_sets.tfstate, "deny_insecure_transport")
    error_message = "policy_sets.tfstate should contain 'deny_insecure_transport'"
  }

  assert {
    condition     = contains(var.s3.policy_sets.tfstate, "deny_unencrypted_object_uploads")
    error_message = "policy_sets.tfstate should contain 'deny_unencrypted_object_uploads'"
  }

  assert {
    condition     = contains(var.s3.policy_sets.tfstate, "deny_incorrect_encryption_headers")
    error_message = "policy_sets.tfstate should contain 'deny_incorrect_encryption_headers'"
  }

  # Test elb policy_sets
  assert {
    condition     = contains(var.s3.policy_sets.elb, "deny_outdated_tls")
    error_message = "policy_sets.elb should contain 'deny_outdated_tls'"
  }

  assert {
    condition     = contains(var.s3.policy_sets.elb, "deny_insecure_transport")
    error_message = "policy_sets.elb should contain 'deny_insecure_transport'"
  }

  assert {
    condition     = contains(var.s3.policy_sets.elb, "allow_elb_service_account")
    error_message = "policy_sets.elb should contain 'allow_elb_service_account'"
  }
}
