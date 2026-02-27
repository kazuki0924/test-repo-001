# This test validates default values and naming for billing and budget in variables_ops.tf

run "unit_test_billing_budget_default_values" {
  command = plan

  variables {
    is_test = true
    common  = var.defaults.common
  }

  # Test default resource_prefix
  assert {
    condition     = var.billing.budget.resource_prefix == "budget-"
    error_message = "billing.budget.resource_prefix should default to 'budget-'"
  }

  # Test default name_short
  assert {
    condition     = var.billing.budget.name_short == "monthly"
    error_message = "billing.budget.name_short should default to 'monthly'"
  }

  # Test default limit_amount
  assert {
    condition     = var.billing.budget.limit_amount == "100"
    error_message = "billing.budget.limit_amount should default to '100'"
  }

  # Test default limit_unit
  assert {
    condition     = var.billing.budget.limit_unit == "USD"
    error_message = "billing.budget.limit_unit should default to 'USD'"
  }

  # Test default time_unit
  assert {
    condition     = var.billing.budget.time_unit == "MONTHLY"
    error_message = "billing.budget.time_unit should default to 'MONTHLY'"
  }
}

run "unit_test_billing_budget_name_construction" {
  command = plan

  variables {
    is_test = true
    common  = var.defaults.common
  }

  # Test budget name construction
  assert {
    condition     = local.budget.name == "project-a-dev-budget-monthly-delete-me"
    error_message = "Budget name should follow naming convention: prefix + resource_prefix + name_short + suffix"
  }
}

run "unit_test_billing_budget_use_name_short" {
  command = plan

  variables {
    is_test = true
    common  = var.defaults.common
    billing = {
      budget = {
        name_short                       = "monthly"
        use_name_short_for_resource_name = true
      }
    }
  }

  # Test that name_short is used directly when use_name_short_for_resource_name is true
  assert {
    condition     = local.budget.name == "monthly"
    error_message = "Budget name should be name_short directly when use_name_short_for_resource_name is true"
  }
}

run "unit_test_billing_budget_default_notifications" {
  command = plan

  variables {
    is_test = true
    common  = var.defaults.common
  }

  # Test default notifications count (3 default notifications)
  assert {
    condition     = length(var.billing.budget.notifications) == 3
    error_message = "billing.budget.notifications should default to 3 entries"
  }

  # Test first notification (80% ACTUAL)
  assert {
    condition     = var.billing.budget.notifications[0].threshold == 80
    error_message = "first notification threshold should be 80"
  }

  assert {
    condition     = var.billing.budget.notifications[0].notification_type == "ACTUAL"
    error_message = "first notification type should be 'ACTUAL'"
  }

  # Test second notification (100% ACTUAL)
  assert {
    condition     = var.billing.budget.notifications[1].threshold == 100
    error_message = "second notification threshold should be 100"
  }

  assert {
    condition     = var.billing.budget.notifications[1].notification_type == "ACTUAL"
    error_message = "second notification type should be 'ACTUAL'"
  }

  # Test third notification (80% FORECASTED)
  assert {
    condition     = var.billing.budget.notifications[2].threshold == 80
    error_message = "third notification threshold should be 80"
  }

  assert {
    condition     = var.billing.budget.notifications[2].notification_type == "FORECASTED"
    error_message = "third notification type should be 'FORECASTED'"
  }
}

run "unit_test_billing_budget_custom_values" {
  command = plan

  variables {
    is_test = true
    common  = var.defaults.common
    billing = {
      budget = {
        limit_amount = "500"
        limit_unit   = "USD"
        time_unit    = "MONTHLY"
        notifications = [
          {
            comparison_operator        = "GREATER_THAN"
            threshold                  = 50
            threshold_type             = "PERCENTAGE"
            notification_type          = "ACTUAL"
            subscriber_email_addresses = ["billing@example.com"]
          },
          {
            comparison_operator        = "GREATER_THAN"
            threshold                  = 90
            threshold_type             = "PERCENTAGE"
            notification_type          = "FORECASTED"
            subscriber_email_addresses = ["billing@example.com", "ops@example.com"]
          }
        ]
      }
    }
  }

  # Test custom limit_amount
  assert {
    condition     = var.billing.budget.limit_amount == "500"
    error_message = "billing.budget.limit_amount should be '500'"
  }

  # Test custom notifications count
  assert {
    condition     = length(var.billing.budget.notifications) == 2
    error_message = "billing.budget.notifications should have 2 entries"
  }

  # Test custom first notification threshold
  assert {
    condition     = var.billing.budget.notifications[0].threshold == 50
    error_message = "first notification threshold should be 50"
  }

  # Test custom subscriber_email_addresses
  assert {
    condition     = length(var.billing.budget.notifications[1].subscriber_email_addresses) == 2
    error_message = "second notification should have 2 subscriber email addresses"
  }
}

run "unit_test_billing_budget_not_created_in_test" {
  command = plan

  variables {
    is_test = true
    common  = var.defaults.common
  }

  # Test budget is not created when is_test is true
  assert {
    condition     = output.budget_name == null
    error_message = "budget_name output should be null when is_test is true"
  }
}
