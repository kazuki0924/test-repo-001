defaults = {
  error_message = "The value is not as expected."
  common = {
    # 消し損じがあっても明らかに削除対象だと分かる名前にする
    suffix = "-delete-me"
    github = {
      owner = "owner"
    }
  }
}

prod = {
  common = {
    env = "prod"
    aws = {
      default_tags = {
        Env = "prod"
      }
    }
    github = {
      org = "org"
    }
  }
}
