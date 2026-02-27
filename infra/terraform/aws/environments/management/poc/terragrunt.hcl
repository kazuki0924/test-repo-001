include "root" {
  path   = "${get_repo_root()}/infra/terraform/shared/root.hcl"
  expose = true
}

# Management account uses dns_root directly (no dns_delegated needed).
# managementアカウントではdns_rootのホストゾーンを直接使用する(サブドメイン委任不要)。
dependency "dns_root" {
  config_path = "../dns_root"

  mock_outputs = {
    route53_zone_id   = "Z0000000000000"
    route53_zone_name = "example.com"
  }
  mock_outputs_allowed_terraform_commands = ["init", "validate", "plan"]
}

terraform {
  source = "${get_repo_root()}//infra/terraform/${include.root.locals.tf_provider}/environments/${include.root.locals.env}/${include.root.locals.module}"
}

inputs = {
  route53_zone_id = dependency.dns_root.outputs.route53_zone_id
  domain_name     = dependency.dns_root.outputs.route53_zone_name
}
