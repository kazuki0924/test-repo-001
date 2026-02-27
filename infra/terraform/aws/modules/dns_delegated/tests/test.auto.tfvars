defaults = {
  error_message = "The value is not as expected."
  common = {
    # 消し損じがあっても明らかに削除対象だと分かる名前にする
    suffix = "-delete-me"
  }
  subdomain = {
    parent_domain_name = "example.com"
    # subdomain_prefix is null by default — falls back to var.common.env ("dev")
  }
}

prod = {
  common = {
    env    = "prod"
    prefix = "project-a-prod-"
    aws = {
      default_tags = {
        Env = "prod"
      }
    }
  }
  subdomain = {
    parent_domain_name = "example.com"
    # subdomain_prefix is null — falls back to var.common.env ("prod")
  }
}
