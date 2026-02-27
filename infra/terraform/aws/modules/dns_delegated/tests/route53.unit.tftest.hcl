# requirements:
# - `terragrunt init` ran in infra/terraform/{provider}/environments/dev/{module}
# - `terraform init` ran in infra/terraform/{provider}/modules/{module}

# refs:
# - https://developer.hashicorp.com/terraform/language/tests
# - https://developer.hashicorp.com/terraform/cli/commands/test
# - https://developer.hashicorp.com/terraform/cli/test
# - https://developer.hashicorp.com/terraform/language/tests#modules

run "unit_test_route53_subdomain_zone_default_values" {
  command = plan

  variables {
    is_test   = true
    common    = var.defaults.common
    subdomain = var.defaults.subdomain
  }

  assert {
    condition     = aws_route53_zone.this.name == "dev.example.com"
    error_message = "zone name should be 'dev.example.com'"
  }

  assert {
    condition     = aws_route53_zone.this.comment == "Managed by Terraform - dev.example.com"
    error_message = "zone comment should contain the subdomain FQDN"
  }

  assert {
    condition     = aws_route53_zone.this.force_destroy == true
    error_message = "force_destroy should be true for non-prod"
  }

  assert {
    condition     = aws_route53_zone.this.tags.Name == "project-a-dev-route53-dev.example.com-delete-me"
    error_message = "tags.Name should follow the naming convention"
  }

  assert {
    condition     = aws_route53_zone.this.tags.NameShort == "route53-dev.example.com"
    error_message = "tags.NameShort should be 'route53-dev.example.com'"
  }
}

run "unit_test_route53_subdomain_zone_prod_values" {
  command = plan

  variables {
    is_test = true
    common = merge(var.defaults.common, {
      env    = "prod"
      prefix = "project-a-prod-"
      aws    = { default_tags = { Env = "prod" } }
    })
    subdomain = var.prod.subdomain
  }

  assert {
    condition     = aws_route53_zone.this.name == "prod.example.com"
    error_message = "zone name should be 'prod.example.com'"
  }

  assert {
    condition     = aws_route53_zone.this.force_destroy == false
    error_message = "force_destroy should be false for prod"
  }

  assert {
    condition     = aws_route53_zone.this.tags.Name == "project-a-prod-route53-prod.example.com-delete-me"
    error_message = "tags.Name should use prod prefix"
  }
}

run "unit_test_route53_subdomain_fqdn_construction" {
  command = plan

  variables {
    is_test = true
    common  = var.defaults.common
    subdomain = merge(var.defaults.subdomain, {
      subdomain_prefix = "staging"
    })
  }

  assert {
    condition     = aws_route53_zone.this.name == "staging.example.com"
    error_message = "zone name should be 'staging.example.com' when subdomain_prefix is 'staging'"
  }

  assert {
    condition     = local.subdomain_fqdn == "staging.example.com"
    error_message = "local.subdomain_fqdn should be 'staging.example.com'"
  }
}
