module "kms" {
  source = "../resource/kms"

  common  = var.common
  secrets = var.secrets
  is_ci   = var.is_ci
  is_test = var.is_test
}
