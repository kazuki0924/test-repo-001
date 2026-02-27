# This test validates default values and naming for GuardDuty in variables_ops.tf

run "unit_test_guardduty_default_values" {
  command = plan

  variables {
    is_test = true
    common  = var.defaults.common
  }

  # Test default enable
  assert {
    condition     = var.guardduty.enable == true
    error_message = "guardduty.enable should default to true"
  }

  # Test default finding_publishing_frequency
  assert {
    condition     = var.guardduty.finding_publishing_frequency == "FIFTEEN_MINUTES"
    error_message = "guardduty.finding_publishing_frequency should default to 'FIFTEEN_MINUTES'"
  }
}

run "unit_test_guardduty_sns_topic_default_values" {
  command = plan

  variables {
    is_test = true
    common  = var.defaults.common
  }

  # Test default SNS topic resource_prefix
  assert {
    condition     = var.guardduty.sns_topic.resource_prefix == "sns-"
    error_message = "guardduty.sns_topic.resource_prefix should default to 'sns-'"
  }

  # Test default SNS topic name_short
  assert {
    condition     = var.guardduty.sns_topic.name_short == "guardduty-findings"
    error_message = "guardduty.sns_topic.name_short should default to 'guardduty-findings'"
  }

  # Test default notification_email_addresses is empty
  assert {
    condition     = length(var.guardduty.sns_topic.notification_email_addresses) == 0
    error_message = "guardduty.sns_topic.notification_email_addresses should default to empty list"
  }
}

run "unit_test_guardduty_sns_topic_name_construction" {
  command = plan

  variables {
    is_test = true
    common  = var.defaults.common
  }

  # Test SNS topic name construction
  assert {
    condition     = local.guardduty_sns_topic.name == "project-a-dev-sns-guardduty-findings-delete-me"
    error_message = "GuardDuty SNS topic name should follow naming convention: prefix + resource_prefix + name_short + suffix"
  }
}

run "unit_test_guardduty_sns_topic_use_name_short" {
  command = plan

  variables {
    is_test = true
    common  = var.defaults.common
    guardduty = {
      sns_topic = {
        name_short                       = "guardduty-findings"
        use_name_short_for_resource_name = true
      }
    }
  }

  # Test that name_short is used directly when use_name_short_for_resource_name is true
  assert {
    condition     = local.guardduty_sns_topic.name == "guardduty-findings"
    error_message = "GuardDuty SNS topic name should be name_short directly when use_name_short_for_resource_name is true"
  }
}

run "unit_test_guardduty_not_created_in_test" {
  command = plan

  variables {
    is_test = true
    common  = var.defaults.common
  }

  # Test GuardDuty detector is not created when is_test is true
  assert {
    condition     = output.guardduty_detector_id == null
    error_message = "guardduty_detector_id output should be null when is_test is true"
  }

  # Test GuardDuty SNS topic is not created when is_test is true
  assert {
    condition     = output.guardduty_sns_topic_arn == null
    error_message = "guardduty_sns_topic_arn output should be null when is_test is true"
  }
}

run "unit_test_guardduty_sns_policy_document" {
  command = plan

  variables {
    is_test = true
    common  = var.defaults.common
  }

  # Test GuardDuty SNS topic policy document is generated
  assert {
    condition     = data.aws_iam_policy_document.guardduty_sns.json != ""
    error_message = "GuardDuty SNS topic policy document should be generated"
  }
}

run "unit_test_guardduty_custom_email_addresses" {
  command = plan

  variables {
    is_test = true
    common  = var.defaults.common
    guardduty = {
      sns_topic = {
        notification_email_addresses = [
          "security@example.com",
          "ops@example.com",
        ]
      }
    }
  }

  # Test custom notification_email_addresses
  assert {
    condition     = length(var.guardduty.sns_topic.notification_email_addresses) == 2
    error_message = "guardduty.sns_topic.notification_email_addresses should have 2 entries"
  }

  # Test first email address
  assert {
    condition     = var.guardduty.sns_topic.notification_email_addresses[0] == "security@example.com"
    error_message = "first notification email should be 'security@example.com'"
  }
}
