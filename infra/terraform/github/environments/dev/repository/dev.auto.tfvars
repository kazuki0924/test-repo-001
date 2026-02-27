# repository = {
#   description                 = "repository description"
#   visibility                  = "private"
#   is_template                 = false
#   allow_auto_merge            = true
#   enable_vulnerability_alerts = true
#   topics                      = ["aws", "terraform", "terragrunt", "github-actions", "python"]
#   environments = {
#     prod = {
#       reviewers = {
#         users = []
#         teams = ["sre"]
#       }
#       deployment_policy = {
#         enabled        = true
#         branch_pattern = "feat/*|fix/*|dev|test|stg|prod"
#       }
#     }
#     stg = {
#       reviewers = {
#         users = []
#         teams = ["sre"]
#       }
#       deployment_policy = {
#         enabled        = true
#         branch_pattern = "feat/*|fix/*|dev|test|stg"
#       }
#     }
#     dev = {
#       reviewers = {
#         users = []
#         teams = []
#       }
#       deployment_policy = {
#         enabled        = false
#         branch_pattern = "feat/*|fix/*|dev"
#       }
#     }
#   }

#   collaborators = {
#     enabled = true
#     users   = []
#     teams = [
#       {
#         slug       = "sre"
#         permission = "admin"
#       },
#       {
#         slug       = "backend"
#         permission = "push"
#       },
#     ]
#   }
# }

# github_apps = [
#   {
#     name            = "my-org-cicd"
#     installation_id = "12345678"
#   },
# ]

# common = {
#   github = {
#     org                    = "my-org"
#     repo                   = "project-a"
#     main_branch            = "prod"
#     git_branching_strategy = "GitLabFlow"
#     phase                  = "IN_ACTIVE_DEVELOPMENT"
#   }
# }
