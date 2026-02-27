# 各環境で共通となるtfvars
# 主にプロジェクト固有となる値を記述する
# 環境毎に異なる値は、各root moduleの{env}.auto.tfvarsで上書きする
# 以下の理由により、上書きされる側となるデフォルトの.auto.tfvarsファイル名は先頭に"."を付与し、上書きする側のファイル名には"."を付与しない
# terraformは*.auto.tfvarsをファイル名のlexical orderで読み込むため、"."で始まるファイルはlexical orderで最初の方に読み込まれる
# e.g.
# - local.hoge.auto.tfvarsを作成し、ローカル実行時に.hoge.auto.tfvarsの値を上書きする
# - .dev.hoge.auto.tfvarsを作成し、dev環境用に値を上書きする
# https://developer.hashicorp.com/terraform/language/values/variables#variable-definition-precedence

# Copy this file to terraform.tfvars and fill in your values

# General
project_name = "project-a"

# Frontend
domain_name      = "dev.my-idp-poc-personal.click"
hosted_zone_name = "my-idp-poc-personal.click"

# API (defaults are fine for dev; override as needed)
vpc_cidr           = "10.0.0.0/16"
availability_zones = ["ap-northeast-1a", "ap-northeast-1c"]
container_port     = 8080
container_cpu      = 256
container_memory   = 512
desired_count      = 1
health_check_path  = "/api/health"

# Database (optional; set deploy_db = true to deploy Aurora PostgreSQL)
deploy_db         = false
database_name     = "app"
db_instance_class = "db.t4g.medium"
db_instance_count = 1
