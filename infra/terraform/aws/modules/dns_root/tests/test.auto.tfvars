defaults = {
  error_message = "The value is not as expected."
  common = {
    # 消し損じがあっても明らかに削除対象だと分かる名前にする
    suffix = "-delete-me"
  }
  dns = {
    domain_name = "example.com"
    subdomain_delegations = [
      {
        name_short = "dev"
        name_servers = [
          "ns-111.awsdns-11.org",
          "ns-222.awsdns-22.co.uk",
          "ns-333.awsdns-33.com",
          "ns-444.awsdns-44.net",
        ]
      }
    ]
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
}
