# requirements:
# - `terragrunt init` ran in infra/terraform/{provider}/environments/dev/{module}
# - `terraform init` ran in infra/terraform/{provider}/modules/{module}

# refs:
# - https://developer.hashicorp.com/terraform/language/tests
# - https://developer.hashicorp.com/terraform/cli/commands/test
# - https://developer.hashicorp.com/terraform/cli/test
# - https://developer.hashicorp.com/terraform/language/tests#modules

run "unit_test_aws_iam_role_works" {
  # refs: https://registry.terraform.io/providers/hashicorp/aws/latest/docs/resources/ecr_registry_scanning_configuration
  command = plan

  variables {
    is_test = true
    common  = var.defaults.common
    github  = var.defaults.github
  }

  assert {
    condition = (
      aws_iam_role.github_actions.name == "project-a-dev-iam-role-github-actions-delete-me"
    )
    error_message = "iam role name should be 'project-a-dev-iam-role-github-actions-delete-me'"
  }

  assert {
    condition = (
      aws_iam_role.github_actions.tags.Name == "project-a-dev-iam-role-github-actions-delete-me"
    )
    error_message = "tags.Name should be 'project-a-dev-iam-role-github-actions-delete-me'"
  }

  assert {
    condition = (
      aws_iam_role.github_actions.tags_all.Env == "dev"
    )
    error_message = "tags_all.Env should be 'dev'"
  }
}

run "unit_test_aws_iam_oidc_provider_works" {
  command = plan

  variables {
    is_test = true
    common  = var.defaults.common
    github  = var.defaults.github
  }

  assert {
    condition     = aws_iam_openid_connect_provider.github.url == "https://token.actions.githubusercontent.com-delete-me"
    error_message = "oidc provider url should be 'https://token.actions.githubusercontent.com-delete-me'"
  }

  assert {
    condition     = contains(aws_iam_openid_connect_provider.github.client_id_list, "sts.amazonaws.com")
    error_message = "client_id_list should contain 'sts.amazonaws.com'"
  }

  assert {
    condition     = length(aws_iam_openid_connect_provider.github.thumbprint_list) > 0
    error_message = "thumbprint_list should not be empty"
  }
}

# Test default policy_arns: PowerUserAccess + IAMFullAccess
run "unit_test_aws_iam_role_default_policy_attachment_works" {
  command = plan

  variables {
    is_test = true
    common  = var.defaults.common
    github  = var.defaults.github
  }

  assert {
    condition     = aws_iam_role_policy_attachment.github_actions_policies["arn:aws:iam::aws:policy/PowerUserAccess"].policy_arn == "arn:aws:iam::aws:policy/PowerUserAccess"
    error_message = "policy_arn for PowerUserAccess should be 'arn:aws:iam::aws:policy/PowerUserAccess'"
  }

  assert {
    condition     = aws_iam_role_policy_attachment.github_actions_policies["arn:aws:iam::aws:policy/IAMFullAccess"].policy_arn == "arn:aws:iam::aws:policy/IAMFullAccess"
    error_message = "policy_arn for IAMFullAccess should be 'arn:aws:iam::aws:policy/IAMFullAccess'"
  }

  assert {
    condition     = aws_iam_role_policy_attachment.github_actions_policies["arn:aws:iam::aws:policy/PowerUserAccess"].role == "project-a-dev-iam-role-github-actions-delete-me"
    error_message = "policy_attachment role should be 'project-a-dev-iam-role-github-actions-delete-me'"
  }
}

# Test alternative policy_arns: AdministratorAccess (for deploying organisation-level resources)
run "unit_test_aws_iam_role_admin_policy_attachment_works" {
  command = plan

  variables {
    is_test = true
    common  = var.defaults.common
    github = merge(var.defaults.github, {
      oidc = merge(var.defaults.github.oidc, {
        iam_role = {
          policy_arns = [
            "arn:aws:iam::aws:policy/AdministratorAccess",
          ]
        }
      })
    })
  }

  assert {
    condition     = aws_iam_role_policy_attachment.github_actions_policies["arn:aws:iam::aws:policy/AdministratorAccess"].policy_arn == "arn:aws:iam::aws:policy/AdministratorAccess"
    error_message = "policy_arn for AdministratorAccess should be 'arn:aws:iam::aws:policy/AdministratorAccess'"
  }

  assert {
    condition     = aws_iam_role_policy_attachment.github_actions_policies["arn:aws:iam::aws:policy/AdministratorAccess"].role == "project-a-dev-iam-role-github-actions-delete-me"
    error_message = "policy_attachment role should be 'project-a-dev-iam-role-github-actions-delete-me'"
  }

  assert {
    condition     = length(aws_iam_role_policy_attachment.github_actions_policies) == 1
    error_message = "should have exactly 1 policy attachment when using AdministratorAccess"
  }
}
