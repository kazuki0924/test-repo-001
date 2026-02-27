# Tests to document the expected default values in variables_aws.tf for DynamoDB
# Side-by-side comparison of variable defaults with test expectations

run "unit_test_dynamodb_table_defaults" {
  command = plan

  variables {
    is_test = true
    common  = var.defaults.common
  }

  # Test resource prefix and naming convention
  assert {
    condition     = aws_dynamodb_table.this["tfstate-lock"].name == "project-a-dev-ddb-tfstate-lock-delete-me"
    error_message = "name should be 'project-a-dev-ddb-tfstate-lock-delete-me' in terraform test"
  }

  # Test default resource_prefix
  assert {
    condition     = can(regex("^project-a-dev-ddb-", aws_dynamodb_table.this["tfstate-lock"].name))
    error_message = "resource_prefix should default to 'ddb-'"
  }

  # Test default hash key
  assert {
    condition     = aws_dynamodb_table.this["tfstate-lock"].hash_key == "LockID"
    error_message = "hash_key should default to 'LockID'"
  }

  # Test attribute defaults
  assert {
    condition     = aws_dynamodb_table.this["tfstate-lock"].attribute[0].name == "LockID"
    error_message = "attribute name should default to 'LockID'"
  }

  assert {
    condition     = aws_dynamodb_table.this["tfstate-lock"].attribute[0].type == "S"
    error_message = "attribute type should default to 'S' (String)"
  }

  # Test that range_key is not set by default
  assert {
    condition     = !contains(keys(aws_dynamodb_table.this["tfstate-lock"]), "range_key")
    error_message = "range_key shouldn't be set by default"
  }

  # Test that ttl is not set by default
  assert {
    condition     = !contains(keys(aws_dynamodb_table.this["tfstate-lock"]), "ttl")
    error_message = "ttl shouldn't be set by default"
  }

  # Test billing mode
  assert {
    condition     = aws_dynamodb_table.this["tfstate-lock"].billing_mode == "PAY_PER_REQUEST"
    error_message = "billing_mode should be 'PAY_PER_REQUEST'"
  }

  # Test that global_secondary_index is empty array by default
  assert {
    condition     = length(aws_dynamodb_table.this["tfstate-lock"].global_secondary_index) == 0
    error_message = "global_secondary_index should be empty array by default"
  }

  # Test that local_secondary_index is empty array by default
  assert {
    condition     = length(aws_dynamodb_table.this["tfstate-lock"].local_secondary_index) == 0
    error_message = "local_secondary_index should be empty array by default"
  }

  # Test that on_demand_throughput is empty array by default
  assert {
    condition     = length(aws_dynamodb_table.this["tfstate-lock"].on_demand_throughput) == 0
    error_message = "on_demand_throughput should be empty array by default"
  }

  # Test point_in_time_recovery configuration
  assert {
    condition     = aws_dynamodb_table.this["tfstate-lock"].point_in_time_recovery[0].enabled == true
    error_message = "point_in_time_recovery.enabled should be true"
  }

  # Test that range_key is null by default
  assert {
    condition     = aws_dynamodb_table.this["tfstate-lock"].range_key == null
    error_message = "range_key should be null by default"
  }

  # Test that replica is empty array by default
  assert {
    condition     = length(aws_dynamodb_table.this["tfstate-lock"].replica) == 0
    error_message = "replica should be empty array by default"
  }

  # Test restore configuration defaults
  assert {
    condition     = aws_dynamodb_table.this["tfstate-lock"].restore_date_time == null
    error_message = "restore_date_time should be null by default"
  }

  assert {
    condition     = aws_dynamodb_table.this["tfstate-lock"].restore_source_name == null
    error_message = "restore_source_name should be null by default"
  }

  assert {
    condition     = aws_dynamodb_table.this["tfstate-lock"].restore_source_table_arn == null
    error_message = "restore_source_table_arn should be null by default"
  }

  assert {
    condition     = aws_dynamodb_table.this["tfstate-lock"].restore_to_latest_time == null
    error_message = "restore_to_latest_time should be null by default"
  }

  # Test server_side_encryption configuration
  assert {
    condition     = aws_dynamodb_table.this["tfstate-lock"].server_side_encryption[0].enabled == true
    error_message = "server_side_encryption.enabled should be true"
  }

  # Test server_side_encryption kms_key_arn not known at plan time
  assert {
    condition     = aws_dynamodb_table.this["tfstate-lock"].server_side_encryption[0].kms_key_arn == "(not yet known)"
    error_message = "server_side_encryption.kms_key_arn should be '(not yet known)' at plan time"
  }

  # Test stream configuration defaults
  assert {
    condition     = aws_dynamodb_table.this["tfstate-lock"].stream_enabled == null
    error_message = "stream_enabled should be null by default"
  }

  # Test stream_arn not known at plan time
  assert {
    condition     = aws_dynamodb_table.this["tfstate-lock"].stream_arn == "(not yet known)"
    error_message = "stream_arn should be '(not yet known)' at plan time"
  }

  # Test stream_label not known at plan time
  assert {
    condition     = aws_dynamodb_table.this["tfstate-lock"].stream_label == "(not yet known)"
    error_message = "stream_label should be '(not yet known)' at plan time"
  }

  # Test stream_view_type not known at plan time
  assert {
    condition     = aws_dynamodb_table.this["tfstate-lock"].stream_view_type == "(not yet known)"
    error_message = "stream_view_type should be '(not yet known)' at plan time"
  }

  # Test table_class default
  assert {
    condition     = aws_dynamodb_table.this["tfstate-lock"].table_class == null
    error_message = "table_class should be null by default"
  }

  # Test specific tag values
  assert {
    condition     = aws_dynamodb_table.this["tfstate-lock"].tags.Name == "project-a-dev-ddb-tfstate-lock-delete-me"
    error_message = "tags.Name should match the table name"
  }

  # Test default deletion protection for non-prod environment
  assert {
    condition     = aws_dynamodb_table.this["tfstate-lock"].deletion_protection_enabled == false
    error_message = "deletion_protection_enabled should default to false for non-prod"
  }

  # Test default timeouts for non-prod environment
  assert {
    condition     = aws_dynamodb_table.this["tfstate-lock"].timeouts.create == "30m"
    error_message = "timeouts.create should be '30m' for non-prod by default"
  }

  assert {
    condition     = aws_dynamodb_table.this["tfstate-lock"].timeouts.update == "60m"
    error_message = "timeouts.update should be '60m' for non-prod by default"
  }

  assert {
    condition     = aws_dynamodb_table.this["tfstate-lock"].timeouts.delete == "10m"
    error_message = "timeouts.delete should be '10m' for non-prod by default"
  }

  # Test tags on the DynamoDB table
  assert {
    condition     = aws_dynamodb_table.this["tfstate-lock"].tags.NameShort == "tfstate-lock"
    error_message = "tags.NameShort should be 'tfstate-lock'"
  }

  # Test comprehensive tags_all values
  assert {
    condition     = aws_dynamodb_table.this["tfstate-lock"].tags_all.Env == "dev"
    error_message = "tags_all.Env should be 'dev'"
  }

  assert {
    condition     = aws_dynamodb_table.this["tfstate-lock"].tags_all.ManagedBy == "terraform"
    error_message = "tags_all.ManagedBy should be 'terraform'"
  }

  assert {
    condition     = aws_dynamodb_table.this["tfstate-lock"].tags_all.Name == "project-a-dev-ddb-tfstate-lock-delete-me"
    error_message = "tags_all.Name should match the table name"
  }

  assert {
    condition     = aws_dynamodb_table.this["tfstate-lock"].tags_all.NameShort == "tfstate-lock"
    error_message = "tags_all.NameShort should be 'tfstate-lock'"
  }

  assert {
    condition     = aws_dynamodb_table.this["tfstate-lock"].tags_all.Org == "my-org"
    error_message = "tags_all.Org should be 'my-org'"
  }

  assert {
    condition     = aws_dynamodb_table.this["tfstate-lock"].tags_all.Region == "ap-northeast-1"
    error_message = "tags_all.Region should be 'ap-northeast-1'"
  }

  assert {
    condition     = aws_dynamodb_table.this["tfstate-lock"].tags_all.Repo == "project-a"
    error_message = "tags_all.Repo should be 'project-a'"
  }

  assert {
    condition     = aws_dynamodb_table.this["tfstate-lock"].tags_all.SystemName == "project-a"
    error_message = "tags_all.SystemName should be 'project-a'"
  }

  # Test import_table is empty by default
  assert {
    condition     = length(aws_dynamodb_table.this["tfstate-lock"].import_table) == 0
    error_message = "import_table should be empty by default"
  }

  # Test read_capacity not set by default
  assert {
    condition     = !contains(keys(aws_dynamodb_table.this["tfstate-lock"]), "read_capacity")
    error_message = "read_capacity shouldn't be set by default"
  }

  # Test write_capacity not set by default
  assert {
    condition     = !contains(keys(aws_dynamodb_table.this["tfstate-lock"]), "write_capacity")
    error_message = "write_capacity shouldn't be set by default"
  }
}

run "unit_test_dynamodb_prod_table_defaults" {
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
    dynamodb = {
      tables = [
        {
          # Minimal table for testing prod defaults
          name_short = "tfstate-lock"
        }
      ]
    }
  }

  # Test default naming for prod environment
  assert {
    condition     = aws_dynamodb_table.this["tfstate-lock"].name == "project-a-prod-ddb-tfstate-lock-delete-me"
    error_message = "name should be 'project-a-prod-ddb-tfstate-lock-delete-me' in production environment"
  }

  # Test default tags for prod environment
  assert {
    condition     = aws_dynamodb_table.this["tfstate-lock"].tags_all.Env == "prod"
    error_message = "tags_all.Env should be 'prod'"
  }

  # Test default deletion_protection_enabled for prod environment
  assert {
    condition     = aws_dynamodb_table.this["tfstate-lock"].deletion_protection_enabled == true
    error_message = "Default deletion_protection_enabled for prod should be true"
  }

  # Test default prod timeouts
  assert {
    condition     = aws_dynamodb_table.this["tfstate-lock"].timeouts.create == "60m"
    error_message = "Default create timeout for prod should be '60m'"
  }

  assert {
    condition     = aws_dynamodb_table.this["tfstate-lock"].timeouts.update == "60m"
    error_message = "Default update timeout for prod should be '60m'"
  }

  assert {
    condition     = aws_dynamodb_table.this["tfstate-lock"].timeouts.delete == "60m"
    error_message = "Default delete timeout for prod should be '60m'"
  }
}

# Test with explicitly specified TTL and GSI to verify their defaults
run "unit_test_dynamodb_with_ttl_and_gsi" {
  command = plan

  variables {
    is_test = true
    common  = var.defaults.common
    dynamodb = {
      tables = [
        {
          name_short             = "with-ttl-gsi",
          ttl                    = {},  # Empty object to trigger default values
          global_secondary_index = [{}] # Empty object to trigger default values
        }
      ]
    }
  }

  # Test default TTL values
  assert {
    condition     = aws_dynamodb_table.this["with-ttl-gsi"].ttl[0].attribute_name == "ttlTimestamp"
    error_message = "ttl.attribute_name should default to 'ttlTimestamp'"
  }

  assert {
    condition     = aws_dynamodb_table.this["with-ttl-gsi"].ttl[0].enabled == true
    error_message = "ttl.enabled should default to true"
  }

  # Test default GSI values
  assert {
    condition     = aws_dynamodb_table.this["with-ttl-gsi"].global_secondary_index[0].hash_key == "hashKey"
    error_message = "global_secondary_index.hash_key should default to 'hashKey'"
  }

  assert {
    condition     = !contains(keys(aws_dynamodb_table.this["with-ttl-gsi"].global_secondary_index[0]), "range_key")
    error_message = "global_secondary_index.range_key shouldn't be set by default"
  }

  assert {
    condition     = aws_dynamodb_table.this["with-ttl-gsi"].global_secondary_index[0].projection_type == "ALL"
    error_message = "global_secondary_index.projection_type should default to 'ALL'"
  }
}

# Additional test to verify the full set of default attributes
run "unit_test_dynamodb_full_resource_config" {
  command = plan

  variables {
    is_test = true
    common  = var.defaults.common
    dynamodb = {
      tables = [
        {
          name_short = "custom-table"
        }
      ]
    }
  }

  # Test resource naming follows the expected pattern
  assert {
    condition     = aws_dynamodb_table.this["custom-table"].name == "project-a-dev-ddb-custom-table-delete-me"
    error_message = "Resource name should follow the pattern: prefix + resource_prefix + name_short + suffix"
  }

  # Test that a custom table still gets default attributes
  assert {
    condition     = aws_dynamodb_table.this["custom-table"].hash_key == "LockID"
    error_message = "hash_key should default to 'LockID' even for custom tables"
  }

  # Test that attributes are correctly set
  assert {
    condition     = length(aws_dynamodb_table.this["custom-table"].attribute) == 1
    error_message = "Should have 1 attribute by default"
  }

  assert {
    condition     = aws_dynamodb_table.this["custom-table"].attribute[0].name == "LockID"
    error_message = "First attribute name should default to 'LockID'"
  }

  assert {
    condition     = aws_dynamodb_table.this["custom-table"].attribute[0].type == "S"
    error_message = "First attribute type should default to 'S'"
  }

  # Test default tags
  assert {
    condition     = contains(keys(aws_dynamodb_table.this["custom-table"].tags), "Name")
    error_message = "Name tag should be present"
  }

  assert {
    condition     = contains(keys(aws_dynamodb_table.this["custom-table"].tags), "NameShort")
    error_message = "NameShort tag should be present"
  }

  assert {
    condition     = aws_dynamodb_table.this["custom-table"].tags.NameShort == "custom-table"
    error_message = "NameShort tag should be set to the name_short value"
  }
}
