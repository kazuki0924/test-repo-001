data "aws_caller_identity" "current" {
  # refs: https://registry.terraform.io/providers/hashicorp/aws/latest/docs/data-sources/caller_identity
}

# Get a list of available Availability Zones in the specified region
data "aws_availability_zones" "available" {
  # refs: https://registry.terraform.io/providers/hashicorp/aws/latest/docs/data-sources/availability_zones
  all_availability_zones = false
  exclude_names          = []
  exclude_zone_ids       = []

  filter {
    name   = "state"
    values = ["available"]
  }

  state = "available"
}
