# ============================================================================
# Identity Center (SSO) Module
# ============================================================================
#
# This module manages AWS IAM Identity Center resources including users, groups,
# permission sets, and account assignments.
#
# Execution modes:
#   1. Management account: Run directly from the management account (default).
#   2. Delegated administrator account: Run from a member account that has been
#      registered as a delegated administrator for sso.amazonaws.com via the
#      org module's delegated_administrators variable. The delegated admin
#      account can manage all Identity Center resources except assignments
#      targeting the management account itself.
#
# 実行モード:
#   1. 管理アカウント: 管理アカウントから直接実行する(デフォルト)。
#   2. 委任管理者アカウント: org moduleのdelegated_administrators変数で
#      sso.amazonaws.comの委任管理者として登録されたメンバーアカウントから実行する。
#      委任管理者アカウントは管理アカウント自体への割り当てを除く全てのIdentity Center
#      リソースを管理可能。
# ============================================================================

locals {
  # Skip Identity Center resource creation during tests
  # テスト時にはIdentity Centerリソースの作成をスキップ
  create_identity_center = !var.is_test

  # SSO instance ID extracted from the instance ARN (e.g., "ssoins-1234567890abcdef")
  # Used to construct the dual-stack access portal URL
  # インスタンスARNからSSO instance IDを抽出(例: "ssoins-1234567890abcdef")
  # デュアルスタックアクセスポータルURLの構築に使用
  sso_instance_id = element(split("/", tolist(data.aws_ssoadmin_instances.this[0].arns)[0]), 1)

  # Resolve account assignments: target_account_name_short -> actual account ID
  # アカウント割り当てのname_shortを実際のアカウントIDに解決する
  account_assignments = [
    for assignment in var.identity_center.account_assignments : merge(assignment, {
      resolved_target_account_id = coalesce(
        assignment.target_account_id,
        try(var.org_account_ids[assignment.target_account_name_short], null)
      )
    })
  ]

  # Format user information as local variables
  # ユーザー情報をローカル変数で整形
  users = [
    for user in var.sso_users : {
      # Use the part before @ in email as name_short
      # emailの@より前の部分をname_shortとして使用
      name_short   = split("@", user.email)[0]
      user_name    = user.email
      display_name = user.name
      # Split the first word as given_name, remaining words as family_name
      # 名前の最初の単語をgiven_name、最後の単語をfamily_nameとして分割
      given_name  = split(" ", user.name)[0]
      family_name = join(" ", slice(split(" ", user.name), 1, length(split(" ", user.name))))
      email       = user.email
      groups      = user.groups
    }
  ]

  permission_sets = [
    for ps in var.identity_center.permission_sets : merge(ps, {
      name = ps.use_name_short_for_resource_name ? ps.name_short : "${var.common.prefix}${ps.resource_prefix}${ps.name_short}${var.common.suffix}"
    })
  ]

  group_memberships = flatten([
    for user in local.users : [
      for group_name_short in user.groups : {
        key              = "${group_name_short}-${user.name_short}"
        group_name_short = group_name_short
        user_name_short  = user.name_short
      }
    ]
  ])
}

# [SSO Admin]

# [Data Sources]
# Retrieves the ARN and identity store ID of the SSO instance.
# 他のSSOリソースで必要となるインスタンスARNとIdentity Store IDを取得する。アカウント内に1つだけ存在する。
data "aws_ssoadmin_instances" "this" {
  # refs: https://registry.terraform.io/providers/hashicorp/aws/latest/docs/data-sources/ssoadmin_instances
  count = 1
}

# [Identity Store Users]
# Manages a user in AWS IAM Identity Center (SSO) Identity Store.
# SSOポータルにログインするユーザーを作成・管理する。メールアドレスをユーザー名として使用し、グループ所属を通じてAWSアカウントへのアクセス権を付与する。
resource "aws_identitystore_user" "this" {
  # refs: https://registry.terraform.io/providers/hashicorp/aws/latest/docs/resources/identitystore_user
  for_each = {
    for user in local.users : user.name_short => user
    if !var.is_test # Skip creation during tests / テスト時には作成しない
  }

  # (Required) The globally unique identifier for the identity store.
  identity_store_id = tolist(data.aws_ssoadmin_instances.this[0].identity_store_ids)[0]

  # (Required) A unique string used to identify the user.
  user_name = each.value.user_name

  # (Required) The name that is typically displayed when the user is referenced.
  display_name = each.value.display_name

  # (Required) Details about the user's full name.
  name {
    # (Required) The user's first name.
    given_name = each.value.given_name
    # (Required) The user's last name.
    family_name = each.value.family_name
  }

  # (Optional) Details about the user's email.
  emails {
    # (Optional) The email address.
    value = each.value.email
    # (Optional) When true, this is the primary email associated with the user.
    primary = true
  }
}

# [Identity Store Groups]
# Manages a group in AWS IAM Identity Center (SSO) Identity Store.
# ユーザーをまとめるグループを作成・管理する。権限セットとアカウントの割り当てはグループ単位で行い、個別ユーザーへの直接割り当てを避ける。
resource "aws_identitystore_group" "this" {
  # refs: https://registry.terraform.io/providers/hashicorp/aws/latest/docs/resources/identitystore_group
  for_each = {
    for group in var.identity_center.groups : group.name_short => group
    if !var.is_test # Skip creation during tests / テスト時には作成しない
  }

  # (Required) The globally unique identifier for the identity store.
  identity_store_id = tolist(data.aws_ssoadmin_instances.this[0].identity_store_ids)[0]

  # (Required) A string containing the name of the group.
  display_name = each.value.display_name

  # (Optional) A string containing the description of the group.
  description = each.value.description
}

# [Identity Store Group Memberships]
# Manages a membership of a user to a group in AWS IAM Identity Center Identity Store.
# ユーザーをグループに所属させる中間リソース。ユーザーは複数グループに所属でき、所属グループ経由で権限が付与される。
resource "aws_identitystore_group_membership" "this" {
  # refs: https://registry.terraform.io/providers/hashicorp/aws/latest/docs/resources/identitystore_group_membership
  depends_on = [aws_identitystore_group.this, aws_identitystore_user.this]

  for_each = {
    for membership in local.group_memberships : membership.key => membership
    if !var.is_test # Skip creation during tests / テスト時には作成しない
  }

  # (Required) The globally unique identifier for the identity store.
  identity_store_id = tolist(data.aws_ssoadmin_instances.this[0].identity_store_ids)[0]

  # (Required) The identifier for a group in the identity store.
  group_id = aws_identitystore_group.this[each.value.group_name_short].group_id

  # (Required) The identifier for a user in the identity store.
  member_id = aws_identitystore_user.this[each.value.user_name_short].user_id
}

# [Permission Sets]
# Manages an SSO Permission Set, a collection of IAM policies that define AWS account access.
# AWSアカウントにログインした際に付与されるIAMポリシーの集合を定義する。セッション時間やリレーステートURLも設定可能。
resource "aws_ssoadmin_permission_set" "this" {
  # refs: https://registry.terraform.io/providers/hashicorp/aws/latest/docs/resources/ssoadmin_permission_set
  for_each = {
    for ps in local.permission_sets : ps.name_short => ps
    if !var.is_test # Skip creation during tests / テスト時には作成しない
  }

  # (Required) The Amazon Resource Name (ARN) of the SSO Instance under which the operation will be executed.
  instance_arn = tolist(data.aws_ssoadmin_instances.this[0].arns)[0]

  # (Required) The name of the Permission Set.
  name = each.value.name

  # (Optional) The description of the Permission Set.
  description = each.value.description

  # (Optional) The length of time that the application user sessions are valid in the ISO-8601 standard. Default: PT1H.
  session_duration = each.value.session_duration

  # (Optional) The relay state URL used to redirect users within the application during the federation authentication process.
  relay_state = each.value.relay_state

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

# [Managed Policy Attachments]
# Attaches an AWS managed IAM policy to an SSO Permission Set.
# AdministratorAccessやReadOnlyAccess等のAWSマネージドポリシーを権限セットに紐づける。複数ポリシーの同時アタッチが可能。
resource "aws_ssoadmin_managed_policy_attachment" "this" {
  # refs: https://registry.terraform.io/providers/hashicorp/aws/latest/docs/resources/ssoadmin_managed_policy_attachment
  depends_on = [aws_ssoadmin_permission_set.this]

  for_each = {
    for pair in flatten([
      for ps in local.permission_sets : [
        for policy_arn in ps.managed_policy_arns : {
          key                = "${ps.name_short}-${replace(basename(policy_arn), "/", "-")}"
          ps_name_short      = ps.name_short
          managed_policy_arn = policy_arn
        }
      ]
    ]) : pair.key => pair
    if !var.is_test # Skip creation during tests / テスト時には作成しない
  }

  # (Required) The Amazon Resource Name (ARN) of the SSO Instance under which the operation will be executed.
  instance_arn = tolist(data.aws_ssoadmin_instances.this[0].arns)[0]

  # (Required) The Amazon Resource Name (ARN) of the Permission Set.
  permission_set_arn = aws_ssoadmin_permission_set.this[each.value.ps_name_short].arn

  # (Required) The IAM managed policy Amazon Resource Name (ARN) to be attached to the Permission Set.
  managed_policy_arn = each.value.managed_policy_arn
}

# [Customer Managed Policy Attachments]
# Attaches a customer managed IAM policy to an SSO Permission Set.
# 自組織で作成したカスタムIAMポリシーを権限セットに紐づける。AWSマネージドポリシーでは対応できない細かい権限制御が必要な場合に使用。
resource "aws_ssoadmin_customer_managed_policy_attachment" "this" {
  # refs: https://registry.terraform.io/providers/hashicorp/aws/latest/docs/resources/ssoadmin_customer_managed_policy_attachment
  depends_on = [aws_ssoadmin_permission_set.this]

  for_each = {
    for pair in flatten([
      for ps in local.permission_sets : [
        for policy in ps.customer_managed_policies : {
          key           = "${ps.name_short}-${policy.name}"
          ps_name_short = ps.name_short
          policy_name   = policy.name
          policy_path   = policy.path
        }
      ]
    ]) : pair.key => pair
    if !var.is_test # Skip creation during tests / テスト時には作成しない
  }

  # (Required) The Amazon Resource Name (ARN) of the SSO Instance under which the operation will be executed.
  instance_arn = tolist(data.aws_ssoadmin_instances.this[0].arns)[0]

  # (Required) The Amazon Resource Name (ARN) of the Permission Set.
  permission_set_arn = aws_ssoadmin_permission_set.this[each.value.ps_name_short].arn

  # (Required) Specifies the name and path of a customer managed policy.
  customer_managed_policy_reference {
    name = each.value.policy_name
    path = each.value.policy_path
  }
}

# [Permission Set Inline Policies]
# Attaches an inline IAM policy to an SSO Permission Set.
# 権限セットに直接インラインポリシーをJSON形式で埋め込む。特定の権限セット専用の細かいポリシーを定義する場合に使用。
resource "aws_ssoadmin_permission_set_inline_policy" "this" {
  # refs: https://registry.terraform.io/providers/hashicorp/aws/latest/docs/resources/ssoadmin_permission_set_inline_policy
  depends_on = [aws_ssoadmin_permission_set.this]

  for_each = {
    for ps in local.permission_sets : ps.name_short => ps
    if !var.is_test && ps.inline_policy != null # Skip during tests or when inline_policy is not specified / テスト時およびinline_policyが未指定の場合は作成しない
  }

  # (Required) The Amazon Resource Name (ARN) of the SSO Instance under which the operation will be executed.
  instance_arn = tolist(data.aws_ssoadmin_instances.this[0].arns)[0]

  # (Required) The Amazon Resource Name (ARN) of the Permission Set.
  permission_set_arn = aws_ssoadmin_permission_set.this[each.value.name_short].arn

  # (Required) The IAM inline policy to attach to a Permission Set.
  inline_policy = each.value.inline_policy
}

# [Permissions Boundary Attachments]
# Attaches a permissions boundary policy to an SSO Permission Set.
# 権限セットが付与できる最大権限の上限を設定する。権限セット自体の権限を制限し、意図しない権限昇格を防止する。
resource "aws_ssoadmin_permissions_boundary_attachment" "this" {
  # refs: https://registry.terraform.io/providers/hashicorp/aws/latest/docs/resources/ssoadmin_permissions_boundary_attachment
  depends_on = [aws_ssoadmin_permission_set.this]

  for_each = {
    for ps in local.permission_sets : ps.name_short => ps
    if !var.is_test && ps.permissions_boundary != null # Skip during tests or when permissions_boundary is not specified / テスト時およびpermissions_boundaryが未指定の場合は作成しない
  }

  # (Required) The Amazon Resource Name (ARN) of the SSO Instance under which the operation will be executed.
  instance_arn = tolist(data.aws_ssoadmin_instances.this[0].arns)[0]

  # (Required) The Amazon Resource Name (ARN) of the Permission Set.
  permission_set_arn = aws_ssoadmin_permission_set.this[each.value.name_short].arn

  # (Required) The permissions boundary policy.
  permissions_boundary {
    # (Optional) ARN of an AWS managed policy. Mutually exclusive with customer_managed_policy_reference.
    # AWS管理ポリシーのARN。customer_managed_policy_referenceと排他。
    managed_policy_arn = each.value.permissions_boundary.managed_policy_arn

    # (Optional) Customer managed policy reference. Mutually exclusive with managed_policy_arn.
    # カスタマー管理ポリシー。managed_policy_arnと排他。
    dynamic "customer_managed_policy_reference" {
      for_each = each.value.permissions_boundary.customer_managed_policy != null ? [each.value.permissions_boundary.customer_managed_policy] : []
      content {
        name = customer_managed_policy_reference.value.name
        path = customer_managed_policy_reference.value.path
      }
    }
  }
}

# [Account Assignments]
# Assigns access to an AWS account for a user or group via an SSO Permission Set.
# 「誰が(ユーザー/グループ)」「どのアカウントに」「どの権限で」アクセスできるかを定義する、SSOの中核となるリソース。
resource "aws_ssoadmin_account_assignment" "this" {
  # refs: https://registry.terraform.io/providers/hashicorp/aws/latest/docs/resources/ssoadmin_account_assignment
  depends_on = [aws_ssoadmin_permission_set.this, aws_identitystore_group.this, aws_identitystore_user.this]

  for_each = {
    for assignment in local.account_assignments : "${assignment.permission_set_name_short}-${coalesce(assignment.target_account_name_short, assignment.target_account_id)}-${assignment.principal_name_short}" => assignment
    if !var.is_test # Skip creation during tests / テスト時には作成しない
  }

  # (Required) The Amazon Resource Name (ARN) of the SSO Instance.
  instance_arn = tolist(data.aws_ssoadmin_instances.this[0].arns)[0]

  # (Required) The Amazon Resource Name (ARN) of the Permission Set that the admin wants to grant the principal access to.
  permission_set_arn = aws_ssoadmin_permission_set.this[each.value.permission_set_name_short].arn

  # (Required) Auto-resolve GUID from principal_name_short. For GROUP, resolve from groups; for USER, resolve from users.
  # principal_name_shortからGUIDを自動解決。GROUPの場合はgroupsから、USERの場合はusersから取得。
  principal_id = (
    each.value.principal_type == "GROUP"
    ? aws_identitystore_group.this[each.value.principal_name_short].group_id
    : aws_identitystore_user.this[each.value.principal_name_short].user_id
  )

  # (Required) The entity type for which the assignment will be created. Valid values: USER, GROUP.
  principal_type = each.value.principal_type

  # (Required) An AWS account identifier, typically a 10-12 digit string.
  # target_account_name_shortが指定された場合はorg_account_idsから解決、target_account_idが指定された場合はそのまま使用
  target_id = each.value.resolved_target_account_id

  # (Required) The entity type for which the assignment will be created. Valid values: AWS_ACCOUNT.
  target_type = "AWS_ACCOUNT"
}

# ============================================================================
# The following resources are commented out as there is no current use case.
# Uncomment and add corresponding variables as needed.
# 以下のリソースは現時点でユースケースがないためコメントアウト。
# 必要に応じてコメントを外し、対応するvariableを追加して使用してください。
# ============================================================================

# [Instance Access Control Attributes (ABAC)]
# Manages ABAC (Attribute-Based Access Control) configuration for Identity Center.
# ユーザー属性(部署、役職等)をIAMポリシー条件で参照可能にし、動的なアクセス制御を実現する。
# refs: https://registry.terraform.io/providers/hashicorp/aws/latest/docs/resources/ssoadmin_instance_access_control_attributes
# Purpose: Enable ABAC to dynamically control access to AWS resources based on user attributes
#          (department, role, etc.). Required when using aws:PrincipalTag in IAM policy Conditions.
# 用途: ABAC(Attribute-Based Access Control)を有効にし、ユーザー属性(部署、役職等)に基づいて
#       AWSリソースへのアクセスを動的に制御する。IAMポリシーのConditionで
#       aws:PrincipalTag を使用する場合に必要。
# Commented out: ABAC is an advanced access control pattern; not needed when basic RBAC suffices.
#                Uncomment when attribute-based dynamic access control is required.
# コメントアウト理由: ABACは高度なアクセス制御パターンであり、基本的なRBAC(Role-Based Access Control)で
#                     十分な場合は不要。属性ベースの動的なアクセス制御が必要になった際にコメントを外す。
#
# resource "aws_ssoadmin_instance_access_control_attributes" "this" {
#   instance_arn = tolist(data.aws_ssoadmin_instances.this[0].arns)[0]
#
#   attribute {
#     key = "Department"
#     value {
#       source = ["${path.department}"]
#     }
#   }
# }

# [Trusted Token Issuer]
# Manages a trusted token issuer for Identity Center token exchange with external IdPs.
# OktaやAuth0等の外部IdPが発行したOIDCトークンをIdentity Centerで信頼し、トークン交換によるアクセスを可能にする。
# refs: https://registry.terraform.io/providers/hashicorp/aws/latest/docs/resources/ssoadmin_trusted_token_issuer
# Purpose: Trust tokens issued by external IdPs (Okta, Auth0, etc.) in Identity Center,
#          enabling access via token exchange.
# 用途: 外部IDプロバイダー(Okta、Auth0等)が発行するトークンをIdentity Centerで信頼し、
#       トークン交換(Token Exchange)によるアクセスを可能にする。
# Commented out: Not needed when Identity Center itself is used as the identity source.
#                Uncomment when token exchange with an external IdP is required.
# コメントアウト理由: Identity Center自体をIDソースとして使用する場合は不要。
#                     外部IdPとのトークン交換が必要になった際にコメントを外す。
#
# resource "aws_ssoadmin_trusted_token_issuer" "this" {
#   instance_arn             = tolist(data.aws_ssoadmin_instances.this[0].arns)[0]
#   name                     = "example-issuer"
#   trusted_token_issuer_type = "OIDC_JWT"
#
#   trusted_token_issuer_configuration {
#     oidc_jwt_configuration {
#       claim_attribute_path          = "email"
#       identity_store_attribute_path = "emails.value"
#       issuer_url                    = "https://example.com"
#       jwks_retrieval_option         = "OPEN_ID_DISCOVERY"
#     }
#   }
# }

# [Application]
# Manages a custom application in Identity Center for SSO integration.
# SSOポータルからサードパーティアプリケーションへのシングルサインオンを設定する。OAuth 2.0ベースのカスタムアプリケーション統合に使用。
# refs: https://registry.terraform.io/providers/hashicorp/aws/latest/docs/resources/ssoadmin_application
# Purpose: Manage custom OAuth 2.0 applications through Identity Center.
#          Used to configure SSO from the portal to third-party applications.
# 用途: Identity Centerを通じてカスタムOAuth 2.0アプリケーションを管理する。
#       SSOポータルからサードパーティアプリケーションへのシングルサインオンを設定する場合に使用。
# Commented out: Not needed when custom application SSO integration is not required.
#                For AWS account access management only, account_assignments is sufficient.
# コメントアウト理由: カスタムアプリケーションのSSO統合が不要な場合は使用しない。
#                     AWSアカウントへのアクセス管理のみであれば、account_assignmentsで十分。
#
# resource "aws_ssoadmin_application" "this" {
#   application_provider_arn = "arn:aws:sso::aws:applicationProvider/custom"
#   instance_arn             = tolist(data.aws_ssoadmin_instances.this[0].arns)[0]
#   name                     = "example-application"
#
#   portal_options {
#     visibility = "ENABLED"
#     sign_in_options {
#       application_url = "https://example.com"
#       origin          = "APPLICATION"
#     }
#   }
# }

# [Application Access Scope]
# Manages access scopes for an Identity Center application.
# SSOアプリケーションがアクセスできるAPIやリソースの範囲をスコープとして制限する。
# refs: https://registry.terraform.io/providers/hashicorp/aws/latest/docs/resources/ssoadmin_application_access_scope
# Purpose: Define access scopes for an SSO application to restrict the range of APIs and resources it can access.
# 用途: SSOアプリケーションのアクセススコープを定義する。
#       アプリケーションがアクセスできるAPIやリソースの範囲を制限する。
# Commented out: Depends on aws_ssoadmin_application resource. Only needed when a custom application is added.
# コメントアウト理由: aws_ssoadmin_applicationリソースに依存。
#                     カスタムアプリケーションを追加した場合にのみ必要。
#
# resource "aws_ssoadmin_application_access_scope" "this" {
#   application_arn     = aws_ssoadmin_application.this.application_arn
#   authorized_targets  = [aws_ssoadmin_application.this.application_arn]
#   scope               = "sso:account:access"
# }

# [Application Assignment]
# Assigns a user or group to an Identity Center application.
# SSOアプリケーションへのアクセスを特定のユーザーやグループに限定する。未割り当てのユーザーはアプリケーションにアクセスできない。
# refs: https://registry.terraform.io/providers/hashicorp/aws/latest/docs/resources/ssoadmin_application_assignment
# Purpose: Assign users or groups to an SSO application to control who can access it.
# 用途: SSOアプリケーションにユーザーやグループを割り当てる。
#       特定のユーザー/グループのみがアプリケーションにアクセスできるよう制御する。
# Commented out: Depends on aws_ssoadmin_application resource. Only needed when a custom application is added.
# コメントアウト理由: aws_ssoadmin_applicationリソースに依存。
#                     カスタムアプリケーションを追加した場合にのみ必要。
#
# resource "aws_ssoadmin_application_assignment" "this" {
#   application_arn = aws_ssoadmin_application.this.application_arn
#   principal_id    = aws_identitystore_user.this["john-smith"].user_id
#   principal_type  = "USER"
# }

# [Application Assignment Configuration]
# Manages whether assignment is required for accessing an Identity Center application.
# アプリケーションへのアクセスに明示的な割り当てを必須とするかどうかを制御する。falseにすると全ユーザーがアクセス可能になる。
# refs: https://registry.terraform.io/providers/hashicorp/aws/latest/docs/resources/ssoadmin_application_assignment_configuration
# Purpose: Configure whether an assignment is required to access the application.
#          Setting assignment_required to false allows all users to access without assignment.
# 用途: アプリケーションへのアクセスに割り当てが必要かどうかを設定する。
#       assignment_requiredをfalseにすると、割り当てなしで全ユーザーがアクセス可能になる。
# Commented out: Depends on aws_ssoadmin_application resource. Only needed when a custom application is added.
# コメントアウト理由: aws_ssoadmin_applicationリソースに依存。
#                     カスタムアプリケーションを追加した場合にのみ必要。
#
# resource "aws_ssoadmin_application_assignment_configuration" "this" {
#   application_arn     = aws_ssoadmin_application.this.application_arn
#   assignment_required = true
# }
