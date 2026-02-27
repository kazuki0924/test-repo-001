defaults = {
  error_message = "The value is not as expected."
  common = {
    # 消し損じがあっても明らかに削除対象だと分かる名前にする
    suffix = "-delete-me"
    github = {
      org                    = "test-org"
      repo                   = "test-repo"
      main_branch            = "prod"
      git_branching_strategy = "GitLabFlow"
      phase                  = "IN_ACTIVE_DEVELOPMENT"
    }
  }
}
