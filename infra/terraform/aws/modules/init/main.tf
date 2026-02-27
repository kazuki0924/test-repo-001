module "s3" {
  source = "../resource/s3"

  common  = var.common
  secrets = var.secrets
  is_ci   = var.is_ci
  is_test = var.is_test

  s3 = {
    buckets = [
      {
        name_short = "tfstate"
        usecase    = "tfstate"
        access_log = {
          bucket = {
            name_short = "ops-log"
          }
          prefix = "access/bucket/tfstate"
        }
      },
      {
        name_short = "ops-log"
        usecase    = "log"
        access_log = {
          bucket = {
            name_short = "ops-log"
          }
          prefix = "access/bucket/ops-log"
        }
      },
    ]
    policy_sets = {}
  }
}
