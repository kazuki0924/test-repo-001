locals {
  organizational_units = [
    for ou in var.organizational_units.units : merge(ou, {
      name = ou.use_name_short_for_resource_name ? ou.name_short : "${var.common.prefix}${ou.resource_prefix}${ou.name_short}${var.common.suffix}"
    })
  ]

  accounts = [
    for acct in var.account.accounts : merge(acct, {
      name = acct.use_name_short_for_resource_name ? acct.name_short : "${var.common.prefix}${acct.resource_prefix}${acct.name_short}${var.common.suffix}"
    })
  ]
}

# [Organizations]
# Manages the AWS Organization for consolidated billing and multi-account management.
# マルチアカウント環境の基盤となるOrganizationを作成する。一括請求、SCP、サービス統合の有効化を管理する。
resource "aws_organizations_organization" "this" {
  # refs: https://registry.terraform.io/providers/hashicorp/aws/latest/docs/resources/organizations_organization
  count = !var.is_test ? 1 : 0 # Skip creation during tests / テスト時には作成しない

  # (Optional) Specify "ALL" (default) or "CONSOLIDATED_BILLING".
  feature_set = var.organizations.feature_set

  # (Optional) List of AWS service principal names for which you want to enable integration with your organization.
  aws_service_access_principals = var.organizations.aws_service_access_principals

  # (Optional) List of Organizations policy types to enable in the Organization Root.
  enabled_policy_types = var.organizations.enabled_policy_types
}

# [Organizational Units]
# Manages an Organizational Unit (OU) within the AWS Organization.
# アカウントを論理的にグループ化するOU(組織単位)を作成する。SCPやタグポリシーをOU単位で適用可能。
resource "aws_organizations_organizational_unit" "this" {
  # refs: https://registry.terraform.io/providers/hashicorp/aws/latest/docs/resources/organizations_organizational_unit
  for_each = {
    for ou in local.organizational_units : ou.name_short => ou
    if !var.is_test # Skip creation during tests / テスト時には作成しない
  }

  # (Required) The name for the organizational unit.
  name = each.value.name

  # (Required) ID of the parent organizational unit, which may be the root.
  parent_id = aws_organizations_organization.this[0].roots[0].id

  # (Optional) Key-value map of resource tags.
  tags = {
    Name      = each.value.name
    NameShort = each.value.name_short
  }

  lifecycle {
    ignore_changes = [
      tags["CreatedAt"],
      tags["CreatedDate"]
    ]
  }
}

# [Delegated Administrators]
# Registers a member account as a delegated administrator for a specified AWS service.
# メンバーアカウントを指定したAWSサービスの委任管理者として登録する。管理アカウントの代わりにそのサービスを管理できるようになる。
resource "aws_organizations_delegated_administrator" "this" {
  # refs: https://registry.terraform.io/providers/hashicorp/aws/latest/docs/resources/organizations_delegated_administrator
  depends_on = [aws_organizations_account.this]

  for_each = {
    for admin in var.delegated_administrators.administrators : "${admin.account_name_short}-${replace(admin.service_principal, ".", "-")}" => admin
    if !var.is_test # Skip creation during tests / テスト時には作成しない
  }

  # (Required) The account ID number of the member account in the organization to register as a delegated administrator.
  account_id = aws_organizations_account.this[each.value.account_name_short].id

  # (Required) The service principal of the AWS service for which you want to make the member account a delegated administrator.
  service_principal = each.value.service_principal
}

# [Accounts]
# Manages a member account within the AWS Organization.
# Organization配下のメンバーアカウントを作成・管理する。OUへの所属やIAMロールの自動作成を設定できる。
resource "aws_organizations_account" "this" {
  # refs: https://registry.terraform.io/providers/hashicorp/aws/latest/docs/resources/organizations_account
  for_each = {
    for acct in local.accounts : acct.name_short => acct
    if !var.is_test # Skip creation during tests / テスト時には作成しない
  }

  # (Required) Friendly name for the member account.
  name = each.value.name

  # (Required) Email address of the owner to assign to the new member account.
  email = each.value.email

  # (Optional) Parent Organizational Unit ID or Root ID for the account.
  # If ou_name_short is specified, reference that OU's ID; otherwise use the Organization root ID.
  # OUのname_shortが指定されている場合はそのOUのIDを参照し、指定されていない場合はOrganizationのルートIDを使用。
  parent_id = (
    each.value.ou_name_short != null
    ? aws_organizations_organizational_unit.this[each.value.ou_name_short].id
    : aws_organizations_organization.this[0].roots[0].id
  )

  # (Optional) The name of an IAM role that Organizations automatically preconfigures in the new member account.
  role_name = each.value.role_name

  # (Optional) If set to ALLOW, the new account enables IAM users to access account billing information if they have the required permissions. If set to DENY, only the root user can access account billing information.
  iam_user_access_to_billing = each.value.iam_user_access_to_billing

  # (Optional) If true, a close account request will be sent and account will be closed. Otherwise, the account will only be removed from the organization.
  close_on_deletion = lookup(
    each.value.close_on_deletion,
    var.common.env == "prod" ? "prod" : "non-prod",
    false
  )

  # (Optional) Whether to also create a GovCloud account.
  create_govcloud = false

  # (Optional) Key-value map of resource tags.
  tags = {
    Name      = each.value.name
    NameShort = each.value.name_short
  }

  lifecycle {
    ignore_changes = [
      tags["CreatedAt"],
      tags["CreatedDate"],
    ]
  }
}
