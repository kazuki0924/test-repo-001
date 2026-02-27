include "root" {
  path   = "${get_repo_root()}/infra/terraform/shared/root.hcl"
  expose = true
}

dependency "dns_delegated" {
  config_path = "../dns_delegated"

  mock_outputs = {
    route53_zone_id   = "Z0000000000000"
    route53_zone_name = "dev.example.com"
  }
  mock_outputs_allowed_terraform_commands = ["init", "validate", "plan"]
}

terraform {
  source = "${get_repo_root()}//infra/terraform/${include.root.locals.tf_provider}/environments/${include.root.locals.env}/${include.root.locals.module}"
}

inputs = {
  route53_zone_id = dependency.dns_delegated.outputs.route53_zone_id
  domain_name     = dependency.dns_delegated.outputs.route53_zone_name
}
