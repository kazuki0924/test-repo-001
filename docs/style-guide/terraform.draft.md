# terraform Style Guide

## General rules of thumb

- **Testability first**: Write testable `terraform`. Don't write `terraform` that's hard to test.

- **Add suffix and prefix to resource names**:
  - **Use a common prefix** for all resources to ensure consistency across the project
    - This helps in identifying resources that belong to the same project or module
  - **Make optional suffix available** for all resources to avoid name collisions in `terraform test`
    - This is to avoid issues when running tests in parallel or affecting existing resources

- **Make resource name patterns explicit**:
  - Not all resources use the same naming conventions as they can have different naming constraints(e.g. max length of 64 characters, not allowed to use underscores, etc.). Make the resource's name patterns explicit in each files to make it easier to scan them accross files

- **Use resource short names for map keys when creating list of resources**:
  - Generally, making each item in the list with their short name as the key makes it easier to reference them later in the code
    - It also makes `terraform test` outputs more readable and easier to understand
  - Example case of using resource short names for object keys in a map and defining the resource name pattern explicitly within resource definition files:

``` terraform
for_each = {
  for dynamodb in var.dynamodb_tables : dynamodb.name_short => merge(dynamodb, {
    name = dynamodb.use_name_short_for_resource_name ? dynamodb.name_short : "${var.common.prefix}${dynamodb.resource_prefix}${dynamodb.name_short}${var.common.suffix}"
  })
}
```

- **Production and non-production values**:
  - Except for certain edge cases, `production` and `non-production` values account for most differences between environments(e.g. in `dev`, `stg`, use options that are more permissive, while in `prod`, use options that are more restrictive)
    - For those reasons, default to defining `prod` and `non-prod` values

- **Define production and non-production values as defaults in variables.tf**: Make it easier to tell which parameters have different values for production and non-production environments

- **Define production and non-production values when they differ**: If the values are the same, don't define them as separate variables. This helps to avoid confusion and makes the code cleaner

- **Use CamelCase for tags**: One of the reasons: AWS VPC uses `Name` tag to display names in the Management Console
