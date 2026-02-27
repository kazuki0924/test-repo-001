# requirements:
# - `terragrunt init` ran in infra/terraform/{provider}/environments/platform/{module}
# - `terraform init` ran in infra/terraform/{provider}/modules/{module}

# refs:
# - https://developer.hashicorp.com/terraform/language/tests
# - https://developer.hashicorp.com/terraform/cli/commands/test
# - https://developer.hashicorp.com/terraform/cli/test
# - https://developer.hashicorp.com/terraform/language/tests#modules

run "unit_test_route53_zone_default_values" {
  command = plan

  variables {
    is_test = true
    common  = var.defaults.common
    dns     = var.defaults.dns
  }

  assert {
    condition     = aws_route53_zone.this.name == "example.com"
    error_message = "zone name should be 'example.com'"
  }

  assert {
    condition     = aws_route53_zone.this.comment == "Managed by Terraform"
    error_message = "zone comment should be 'Managed by Terraform'"
  }

  assert {
    condition     = aws_route53_zone.this.force_destroy == true
    error_message = "force_destroy should be true for non-prod"
  }

  assert {
    condition     = aws_route53_zone.this.tags.Name == "project-a-dev-route53-example.com-delete-me"
    error_message = "tags.Name should follow the naming convention"
  }

  assert {
    condition     = aws_route53_zone.this.tags.NameShort == "route53-example.com"
    error_message = "tags.NameShort should be 'route53-example.com'"
  }
}

run "unit_test_route53_zone_prod_values" {
  command = plan

  variables {
    is_test = true
    common = merge(var.defaults.common, {
      env    = "prod"
      prefix = "project-a-prod-"
      aws    = { default_tags = { Env = "prod" } }
    })
    dns = var.defaults.dns
  }

  assert {
    condition     = aws_route53_zone.this.force_destroy == false
    error_message = "force_destroy should be false for prod"
  }

  assert {
    condition     = aws_route53_zone.this.tags.Name == "project-a-prod-route53-example.com-delete-me"
    error_message = "tags.Name should use prod prefix"
  }
}

run "unit_test_route53_ns_delegation_default_values" {
  command = plan

  variables {
    is_test = true
    common  = var.defaults.common
    dns     = var.defaults.dns
  }

  assert {
    condition     = aws_route53_record.subdomain_delegation["dev"].name == "dev.example.com"
    error_message = "NS delegation record name should be 'dev.example.com'"
  }

  assert {
    condition     = aws_route53_record.subdomain_delegation["dev"].type == "NS"
    error_message = "NS delegation record type should be 'NS'"
  }

  assert {
    condition     = aws_route53_record.subdomain_delegation["dev"].ttl == 172800
    error_message = "NS delegation record TTL should default to 172800"
  }

  assert {
    condition     = length(aws_route53_record.subdomain_delegation["dev"].records) == 4
    error_message = "NS delegation record should have 4 name servers"
  }

  assert {
    condition     = aws_route53_record.subdomain_delegation["dev"].allow_overwrite == true
    error_message = "allow_overwrite should be true"
  }
}

run "unit_test_route53_multiple_delegations" {
  command = plan

  variables {
    is_test = true
    common  = var.defaults.common
    dns = merge(var.defaults.dns, {
      subdomain_delegations = [
        {
          name_short = "dev"
          name_servers = [
            "ns-111.awsdns-11.org",
            "ns-222.awsdns-22.co.uk",
            "ns-333.awsdns-33.com",
            "ns-444.awsdns-44.net",
          ]
        },
        {
          name_short = "stg"
          name_servers = [
            "ns-555.awsdns-55.org",
            "ns-666.awsdns-66.co.uk",
            "ns-777.awsdns-77.com",
            "ns-888.awsdns-88.net",
          ]
          ttl = 300
        }
      ]
    })
  }

  assert {
    condition     = aws_route53_record.subdomain_delegation["dev"].name == "dev.example.com"
    error_message = "dev NS delegation record name should be 'dev.example.com'"
  }

  assert {
    condition     = aws_route53_record.subdomain_delegation["stg"].name == "stg.example.com"
    error_message = "stg NS delegation record name should be 'stg.example.com'"
  }

  assert {
    condition     = aws_route53_record.subdomain_delegation["stg"].ttl == 300
    error_message = "stg NS delegation record TTL should be 300"
  }
}
