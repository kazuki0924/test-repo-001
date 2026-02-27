# terraform Style Guide

This guide outlines the style, standards, best practices, tips and tricks for writing terraform and terragrunt configuration in this project.

> [!NOTE]
> This project uses **Terragrunt** as a thin orchestration layer on top of terraform. Terragrunt handles backend configuration, symlink management, file generation, and variable injection. All resource definitions and module logic remain in standard terraform (`.tf` files).

- [terraform Style Guide](#terraform-style-guide)
  - [Glossary](#glossary)
  - [Architecture overview](#architecture-overview)
    - [Module hierarchy](#module-hierarchy)
    - [Directory structure](#directory-structure)
  - [General principles](#general-principles)
  - [Naming conventions](#naming-conventions)
    - [Resource naming pattern](#resource-naming-pattern)
    - [Resource prefixes](#resource-prefixes)
    - [File naming](#file-naming)
    - [Variable naming](#variable-naming)
    - [Terraform identifiers](#terraform-identifiers)
  - [File organization](#file-organization)
    - [Infra module file structure](#infra-module-file-structure)
    - [Resource module file structure](#resource-module-file-structure)
    - [Shared files and symlinks](#shared-files-and-symlinks)
    - [File ordering within a `.tf` file](#file-ordering-within-a-tf-file)
  - [Resource definitions](#resource-definitions)
    - [Resource file structure](#resource-file-structure)
    - [Comments and documentation](#comments-and-documentation)
    - [Section headers](#section-headers)
    - [`for_each` patterns](#for_each-patterns)
    - [Dynamic blocks](#dynamic-blocks)
    - [Dependencies](#dependencies)
  - [Variables](#variables)
    - [Variable file structure](#variable-file-structure)
    - [Variable declaration pattern](#variable-declaration-pattern)
    - [Common variable object](#common-variable-object)
    - [Secrets variable](#secrets-variable)
    - [Flag variables](#flag-variables)
    - [Provider-specific variables](#provider-specific-variables)
    - [Default values](#default-values)
      - [`(Optional)` vs `(Required)` attribute descriptions](#optional-vs-required-attribute-descriptions)
      - [Array defaults](#array-defaults)
      - [Avoiding `null` defaults](#avoiding-null-defaults)
    - [Validations](#validations)
  - [Environment-specific configuration](#environment-specific-configuration)
    - [Production vs non-production pattern](#production-vs-non-production-pattern)
    - [Timeouts](#timeouts)
  - [Tags](#tags)
    - [Required tags](#required-tags)
    - [Default tags via provider](#default-tags-via-provider)
    - [Lifecycle ignores for tags](#lifecycle-ignores-for-tags)
  - [Terragrunt configuration](#terragrunt-configuration)
    - [Design philosophy](#design-philosophy)
    - [Terragrunt file inventory](#terragrunt-file-inventory)
    - [Root configuration (`root.hcl`)](#root-configuration-roothcl)
    - [Provider-specific root (`root_<provider>.hcl`)](#provider-specific-root-root_providerhcl)
    - [Environment root module (`terragrunt.hcl`)](#environment-root-module-terragrunthcl)
    - [Infra module marker (`terragrunt.hcl`)](#infra-module-marker-terragrunthcl)
    - [Inputs pattern](#inputs-pattern)
    - [Generated files](#generated-files)
    - [Symlink hooks](#symlink-hooks)
    - [Conditional import pattern](#conditional-import-pattern)
    - [Template files (`*.tftpl`)](#template-files-tftpl)
    - [Shared `.tf` files](#shared-tf-files)
    - [Resource module symlink script](#resource-module-symlink-script)
    - [Bash scripts for data transformation](#bash-scripts-for-data-transformation)
  - [Testing](#testing)
    - [Test file structure](#test-file-structure)
    - [Test naming conventions](#test-naming-conventions)
    - [Test variables (`test.auto.tfvars`)](#test-variables-testautohtfvars)
    - [Test patterns](#test-patterns)
    - [Testability guidelines](#testability-guidelines)
  - [Security](#security)
    - [Sensitive data](#sensitive-data)
    - [Security scanner suppressions](#security-scanner-suppressions)
  - [Tools](#tools)
  - [Best practices](#best-practices)
  - [References](#references)

## Glossary

Understanding the module hierarchy terminology used throughout this project:

| Term | Japanese | Description |
| :- | :- | :- |
| root module | 親モジュール | Calls infra modules. Separated by environment (e.g., `aws/environments/dev/init/`) |
| infra module | 子モジュール | Called by root modules. Groups multiple resources together (e.g., `aws/modules/init/`) |
| resource module | 孫モジュール | Called by infra modules. Manages fine-grained resource groups for reuse (e.g., `aws/modules/resource/s3/`) |

## Architecture overview

### Module hierarchy

```
root module (environments/<env>/<module>/)
  └── infra module (modules/<module>/)
        └── resource module (modules/resource/<resource_type>/)
```

- **root modules** live under `environments/` and are separated by environment (`dev`, `stg`, `prod`, `sdbx`). Terragrunt generates most files here (backend, versions, main, symlinks)
- **infra modules** live under `modules/` and contain the actual resource definitions. They group related resources into a logical unit (e.g., `init` = S3 + DynamoDB + IAM + KMS)
- **resource modules** live under `modules/resource/` and provide reusable, fine-grained resource definitions that multiple infra modules can call

### Directory structure

```
infra/terraform/
├── terragrunt.hcl                      # Marker file for terragrunt root
├── shared/                             # Cross-provider shared files
│   ├── root.hcl                        # Root terragrunt configuration
│   ├── variables_common.tf             # Common variables (symlinked everywhere)
│   ├── locals_common.tf                # Common locals (symlinked everywhere)
│   └── data_common.tf                  # Common data sources (symlinked everywhere)
├── aws/
│   ├── shared/
│   │   ├── root_aws.hcl               # AWS-specific terragrunt root
│   │   ├── provider.tf                 # AWS provider config (symlinked)
│   │   ├── variables_aws.tf            # AWS-specific variables (symlinked)
│   │   └── templatefile/              # Templates for generated files
│   │       ├── versions.tf.tftpl
│   │       └── <module>/
│   │           ├── main.tf.tftpl
│   │           └── import.tf.tftpl   # Only for modules needing conditional imports
│   ├── environments/
│   │   ├── dev/
│   │   │   └── init/
│   │   │       └── terragrunt.hcl      # root module config
│   │   ├── sdbx/
│   │   └── prod/
│   └── modules/
│       ├── init/                       # infra module
│       │   ├── 01_s3.tf
│       │   ├── 02_dynamodb.tf
│       │   ├── 03_iam.tf
│       │   ├── 04_kms.tf
│       │   ├── terragrunt.hcl
│       │   └── tests/
│       │       ├── s3.unit.tftest.hcl
│       │       ├── dynamodb.unit.tftest.hcl
│       │       └── test.auto.tfvars
│       └── resource/                   # resource modules
│           ├── s3/
│           │   └── main.tf
│           └── kms/
│               └── main.tf
└── github/
    ├── shared/
    │   ├── provider.tf
    │   └── variables_github.tf
    ├── environments/
    └── modules/
```

## General principles

- **Testability first**: Write testable terraform. Structure code so that `terraform test` can validate resource configurations with `command = plan` without creating real resources
- **Explicit over implicit**: Make resource name patterns, environment-specific values, and optional arguments visible in the code rather than relying on hidden defaults
- **DRY through symlinks**: Use Terragrunt symlink hooks to share common files (`variables_common.tf`, `locals_common.tf`, `data_common.tf`, `provider.tf`) across modules instead of duplicating them
- **Sensible defaults / living documentation**: Use `optional()` with defaults in variable types so that modules work with minimal input while allowing full customization. Variable files serve as living documentation — every attribute and array should have defaults that demonstrate the expected structure and realistic values
- **Security by default**: Apply security best practices (encryption, TLS enforcement, public access blocking) as defaults, not opt-ins

## Naming conventions

### Resource naming pattern

All resource names follow a consistent pattern:

```
${var.common.prefix}${resource_prefix}${name_short}${var.common.suffix}
```

| Component | Source | Example |
| :- | :- | :- |
| `prefix` | `var.common.prefix` (set by Terragrunt from system + env) | `project-a-dev-` |
| `resource_prefix` | Service abbreviation defined per resource variable | `s3-`, `ddb-`, `kms-` |
| `name_short` | Descriptive short name for the specific resource | `tfstate`, `ops-log` |
| `suffix` | `var.common.suffix` (empty normally, `-delete-me` in tests) | `-delete-me` |

Full example: `project-a-dev-s3-tfstate` (or `project-a-dev-s3-tfstate-delete-me` in tests)

- **Use a common prefix** for all resources to ensure consistency and easy identification
- **Make optional suffix available** for all resources to avoid name collisions in `terraform test`
- **Make resource name patterns explicit** in each resource file, not hidden in shared logic. Different resources can have different naming constraints (max length, character restrictions)

### Short name override (`use_name_short_for_resource_name`)

Some AWS resources have strict naming constraints (e.g., SSO Permission Set max 32 characters, AWS account name max 50 characters, S3 bucket max 63 characters, IAM role max 64 characters). When the full naming convention (`prefix + resource_prefix + name_short + suffix`) would exceed these limits, use `use_name_short_for_resource_name = true` to use `name_short` directly as the AWS resource name.

一部のAWSリソースには厳密な命名制約がある(例: SSO Permission Set最大32文字、AWSアカウント名最大50文字、S3バケット最大63文字、IAMロール最大64文字)。フルネーミング規則(`prefix + resource_prefix + name_short + suffix`)がこれらの制限を超える場合、`use_name_short_for_resource_name = true`を指定して`name_short`をそのままAWSリソース名として使用する。

#### Variable definition

Every resource variable that has both `resource_prefix` and `name_short` must include `use_name_short_for_resource_name`:

```hcl
variable "example_resource" {
  type = object({
    resource_prefix = optional(string, "example-")
    name_short      = optional(string, "my-resource")
    # (Optional) When true, use name_short directly as the AWS resource name instead of the full naming convention.
    # trueの場合、フルネーミング規則の代わりにname_shortをそのままAWSリソース名として使用する。
    use_name_short_for_resource_name = optional(bool, false)
  })
}
```

#### Name construction in locals

Use a ternary expression in the name construction:

```hcl
locals {
  items = [
    for item in var.example_resource.items : merge(item, {
      name = item.use_name_short_for_resource_name ? item.name_short : "${var.common.prefix}${item.resource_prefix}${item.name_short}${var.common.suffix}"
    })
  ]
}
```

#### Usage in `.auto.tfvars`

Set `use_name_short_for_resource_name = true` per-resource when the full name would exceed AWS naming limits:

```hcl
# Organization accounts - AWS account name has a 50-character limit
account = {
  accounts = [
    {
      name_short                       = "project-a-dev"
      use_name_short_for_resource_name = true
      email                            = "aws+project-a-dev@example.com"
      ou_name_short                    = "project-a"
    }
  ]
}
```

#### Key rules

- Default is `false` — the full naming convention is used unless explicitly overridden
- The `NameShort` tag always stores the short name regardless of this setting, so resources remain identifiable
- The `Name` tag reflects the actual resource name (either full or short)
- This is a per-resource setting, not a global toggle — different resources in the same module can use different strategies

### Resource prefixes

Use short, recognizable abbreviations as resource prefixes:

| Service | Prefix |
| :- | :- |
| S3 | `s3-` |
| DynamoDB | `ddb-` |
| KMS | `kms-` |
| KMS (replica) | `kms-replica-` |
| IAM Role | `iam-role-` or `iamr-` |
| VPC | `vpc-` |
| Subnet | `subnet-` |
| ECR | `ecr-` |

### File naming

- **AWS infra modules**: Use zero-padded numbered prefixes to indicate dependency order
  - `01_s3.tf`, `02_dynamodb.tf`, `03_iam.tf`, `04_kms.tf`
  - Order files by dependency (foundational resources first)
- **GitHub modules**: No numbered prefixes, use descriptive names
  - `repository.tf`, `branch_protection.tf`, `rulesets.tf`
- **Resource modules**: Use `main.tf` for the primary resource file
- **Variable files**: Use `variables_<scope>.tf` pattern
  - `variables_common.tf` - cross-provider common variables
  - `variables_aws.tf` - AWS-specific variables
  - `variables_github.tf` - GitHub-specific variables
- **Shared files**: Use `_common` suffix for cross-provider files
  - `locals_common.tf`, `data_common.tf`, `variables_common.tf`
- **Test files**: Use `<resource>.unit.tftest.hcl` pattern
  - `s3.unit.tftest.hcl`, `dynamodb.unit.tftest.hcl`
- **Template files**: Use `.tftpl` extension
  - `versions.tf.tftpl`, `main.tf.tftpl`, `import.tf.tftpl`

### Variable naming

- **Variables**: Use `snake_case` for variable names
- **Object keys for prod/non-prod**: Use `prod` and `non-prod` as literal keys

  ```hcl
  force_destroy = optional(object({
    non-prod = optional(bool, true)
    prod     = optional(bool, false)
  }), {})
  ```

- **Resource short names**: Use `name_short` as the key for `for_each` maps

  ```hcl
  for_each = { for bucket in local.buckets : bucket.name_short => bucket }
  ```

### Terraform identifiers

- **Resource logical names**: Use `this` for single-instance resources or descriptive names for specific ones
  - `aws_s3_bucket.this`, `aws_dynamodb_table.this`
  - `aws_iam_role.github_actions`, `aws_kms_key.sops`
- **Module names**: Use the service or purpose as the module name
  - `module "s3"`, `module "kms"`
- **Locals**: Use descriptive names that indicate the data transformation
  - `local.buckets`, `local.keys`, `local.iam_role`

## File organization

### Infra module file structure

```
infra/terraform/aws/modules/<module_name>/
├── XX_<resource_group>.tf          # Numbered resource files
├── outputs.tf                      # All output blocks (MUST be in a dedicated file)
├── variables_common.tf             # Symlink (DO NOT create manually)
├── variables_aws.tf                # Symlink (DO NOT create manually)
├── provider.tf                     # Symlink (DO NOT create manually)
├── data_common.tf                  # Symlink (DO NOT create manually)
├── locals_common.tf                # Symlink (DO NOT create manually)
├── terragrunt.hcl                  # Module-level terragrunt marker
├── main.tf                         # Module calls (generated by terragrunt)
└── tests/
    ├── <resource>.unit.tftest.hcl  # Unit tests per resource group
    └── test.auto.tfvars            # Test variable overrides
```

> [!IMPORTANT]
> **Outputs MUST be in a dedicated `outputs.tf` file.** Never mix `output` blocks with `resource`, `module`, `locals`, or other block types. This applies to both infra modules and template files (`outputs.tf.tftpl`).

### Resource module file structure

```
infra/terraform/aws/modules/resource/<resource_type>/
├── main.tf                         # Resource definitions
├── outputs.tf                      # All output blocks
├── variables_common.tf             # Symlink (DO NOT create manually)
└── variables_aws.tf                # Symlink (DO NOT create manually)
```

### Shared files and symlinks

The following files are **managed by Terragrunt symlink hooks** and must NOT be created manually in module directories:

| File | Source | Scope |
| :- | :- | :- |
| `variables_common.tf` | `infra/terraform/shared/variables_common.tf` | All modules |
| `locals_common.tf` | `infra/terraform/shared/locals_common.tf` | All modules |
| `data_common.tf` | `infra/terraform/shared/data_common.tf` | All modules |
| `provider.tf` | `infra/terraform/<provider>/shared/provider.tf` | Provider modules |
| `variables_<provider>.tf` | `infra/terraform/<provider>/shared/variables_<provider>.tf` | Provider modules |
| `versions.tf` | Generated from `templatefile/versions.tf.tftpl` | All modules |
| `main.tf` | Generated from `templatefile/<module>/main.tf.tftpl` | Root modules |
| `outputs.tf` | Generated from `templatefile/<module>/outputs.tf.tftpl` | Root modules |
| `backend.tf` | Generated by `remote_state` block | Root modules |
| `import.tf` | Generated from `templatefile/<module>/import.tf.tftpl` | Root modules (only modules needing conditional imports) |

### File ordering within a `.tf` file

Within a single resource file, order blocks as follows:

1. `locals` - name construction and data transformations
1. Section header comment
1. Primary resource (e.g., `aws_s3_bucket.this`)
1. Sub-resources in logical order (e.g., versioning, encryption, public access, logging)
1. Related data sources (e.g., IAM policy documents)
1. Policy/attachment resources

## Resource definitions

### Resource file structure

Each resource `.tf` file should follow this pattern:

```hcl
locals {
  # Construct resource names using the naming convention
  # Use name_short directly when use_name_short_for_resource_name is true (for resources with naming constraints)
  items = [
    for item in var.resource.items : merge(item, {
      name = item.use_name_short_for_resource_name ? item.name_short : "${var.common.prefix}${item.resource_prefix}${item.name_short}${var.common.suffix}"
    })
  ]
}

# [Provider Subcategory]
# Brief English description of what this resource is (from provider documentation).
resource "provider_resource_type" "this" {
  # refs: https://registry.terraform.io/providers/hashicorp/aws/latest/docs/resources/<type>
  for_each = { for item in local.items : item.name_short => item }

  # (Required) Description from terraform Registry documentation.
  name = each.value.name

  # (Optional) Description from terraform Registry documentation.
  some_setting = each.value.some_setting

  # (Optional) A map of tags to assign to the resource.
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

  timeouts {
    create = each.value.timeouts[var.common.env == "prod" ? "prod" : "non-prod"].create
    update = each.value.timeouts[var.common.env == "prod" ? "prod" : "non-prod"].update
    delete = each.value.timeouts[var.common.env == "prod" ? "prod" : "non-prod"].delete
  }
}
```

### Comments and documentation

1. **Registry reference**: Every `resource` and `data` block MUST have a `# refs:` comment with the terraform Registry URL as the first line inside the block

   ```hcl
   resource "aws_s3_bucket" "this" {
     # refs: https://registry.terraform.io/providers/hashicorp/aws/latest/docs/resources/s3_bucket
   ```

1. **Argument descriptions**: Every argument MUST have a comment with `(Required)` or `(Optional)` and the description from terraform Registry documentation

   ```hcl
   # (Optional, Forces new resource) Name of the bucket.
   # If omitted, Terraform will assign a random, unique name.
   bucket = each.value.name

   # (Optional, Default: false) Boolean that indicates all objects should be
   # deleted from the bucket when the bucket is destroyed.
   force_destroy = lookup(each.value.force_destroy, var.common.env == "prod" ? "prod" : "non-prod", false)
   ```

1. **Resource description comment**: Every resource block MUST have both an English and Japanese description comment placed immediately after the section header and before the `resource` or `data` block
   - **English**: A brief one-line description of what the resource is, taken directly from the Terraform provider documentation
   - **Japanese**: A more descriptive explanation that provides additional context about how or why the resource is used in practice (not a direct translation of the English)

   ```hcl
   # [Identity Store Users]
   # Manages a user in AWS IAM Identity Center (SSO) Identity Store.
   # SSOポータルにログインするユーザーを作成・管理する。メールアドレスをユーザー名として使用し、グループ所属を通じてAWSアカウントへのアクセス権を付与する。
   resource "aws_identitystore_user" "this" {
   ```

   ```hcl
   # [Organizations]
   # Manages the AWS Organization for consolidated billing and multi-account management.
   # マルチアカウント環境の基盤となるOrganizationを作成する。一括請求、SCP、サービス統合の有効化を管理する。
   resource "aws_organizations_organization" "this" {
   ```

1. **Bilingual comments for business logic**: Business logic, security decisions, and domain-specific context MUST have both English and Japanese comments. Write the English comment first, followed by the Japanese comment on the next line. The Japanese comment should not be a direct translation — it should provide additional context or explain the reasoning in a way that is natural and descriptive

   ```hcl
   # Deny access over non-TLS connections
   # TLS通信以外のアクセスを拒否
   sid = "DenyInsecureTransport"

   # Enable only when the bucket usecase is logging
   # 用途がログの場合に有効化
   if contains(["log"], bucket.usecase)
   ```

1. **External documentation references**: Reference AWS/GitHub docs when relevant

   ```hcl
   # refs:
   # - https://docs.aws.amazon.com/AmazonS3/latest/userguide/enable-server-access-logging.html
   ```

1. **Explicitly set optional arguments**: Set optional arguments to `null` or `false` when not used to make configuration self-documenting

   ```hcl
   # (Optional) IPv6 CIDR block to request from an IPAM Pool.
   ipv6_cidr_block = null

   # (Optional, Forces new resource) Boolean indicating whether this bucket
   # has an Object Lock configuration enabled.
   object_lock_enabled = false
   ```

### Section headers

Use `# [Category]` bracket headers to separate sections within resource files. The category name **MUST match the exact `subcategory` value from the [Terraform AWS Provider documentation](https://registry.terraform.io/providers/hashicorp/aws/latest/docs)** (defined in each resource page's frontmatter).

```hcl
# [S3 (Simple Storage)]
resource "aws_s3_bucket" "this" {
```

```hcl
# [Organizations]
resource "aws_organizations_organization" "this" {
```

```hcl
# [SSO Admin]
data "aws_ssoadmin_instances" "this" {
```

When a single file contains resources from multiple provider categories, use separate bracket headers for each:

```hcl
# [S3 (Simple Storage)]
resource "aws_s3_bucket" "this" { ... }

# [IAM (Identity & Access Management)]
data "aws_iam_policy_document" "deny_insecure_transport" {
```

Common AWS provider subcategory names used in this project:

| Resource prefix | Provider subcategory |
| :- | :- |
| `aws_s3_*` | `S3 (Simple Storage)` |
| `aws_dynamodb_*` | `DynamoDB` |
| `aws_iam_*` | `IAM (Identity & Access Management)` |
| `aws_kms_*` | `KMS (Key Management)` |
| `aws_organizations_*` | `Organizations` |
| `aws_ssoadmin_*` | `SSO Admin` |

> [!NOTE]
> Do **not** use dashed-line separators (`# ------`). Use `# [Category]` bracket headers exclusively.

### `for_each` patterns

Use `name_short` as the map key when iterating over resource lists. This makes `terraform test` output more readable and makes it easier to reference resources elsewhere in the code.

```hcl
# From a list variable - use name_short as key
for_each = { for bucket in local.buckets : bucket.name_short => bucket }

# With name construction in the for expression (supports use_name_short_for_resource_name)
for_each = {
  for dynamodb in var.dynamodb.tables : dynamodb.name_short => merge(dynamodb, {
    name = dynamodb.use_name_short_for_resource_name ? dynamodb.name_short : "${var.common.prefix}${dynamodb.resource_prefix}${dynamodb.name_short}${var.common.suffix}"
  })
}

# With conditional filtering
for_each = {
  for bucket in local.buckets : bucket.name_short => bucket
  if contains(["log"], bucket.usecase)
}
```

### Dynamic blocks

Use dynamic blocks for optional or conditional nested configurations:

```hcl
# Optional TTL configuration
dynamic "ttl" {
  for_each = each.value.ttl != null ? [each.value.ttl] : []

  content {
    attribute_name = ttl.value.attribute_name
    enabled        = ttl.value.enabled
  }
}

# Optional Global Secondary Index
dynamic "global_secondary_index" {
  for_each = each.value.global_secondary_index != null ? each.value.global_secondary_index : []

  content {
    name            = global_secondary_index.value.name
    hash_key        = global_secondary_index.value.hash_key
    range_key       = global_secondary_index.value.range_key
    projection_type = global_secondary_index.value.projection_type
  }
}
```

### Dependencies

- Use `depends_on` when terraform cannot infer the dependency from resource references
- List dependencies in the order they should be created
- Prefer implicit dependencies (resource references) over explicit `depends_on` when possible

```hcl
resource "aws_s3_bucket_versioning" "this" {
  depends_on = [aws_s3_bucket.this]
  for_each   = { for bucket in local.buckets : bucket.name_short => bucket }

  bucket = aws_s3_bucket.this[each.value.name_short].id
}
```

### Commented-out resources for future use

Each resource file SHOULD include **all relevant resources** for the service it manages — including resources that do not have a current use case. Resources without an active use case MUST be **commented out** with proper bilingual documentation explaining:

1. What the resource does (bilingual resource description)
2. When you would use it (purpose / 用途)
3. Why it is currently commented out (reason / コメントアウト理由)

This pattern serves as a **living reference catalog** for the team, reducing the need to search provider documentation when a new use case arises.

#### Format

Use a separator block before the commented-out section, followed by each resource with its documentation:

```hcl
# ============================================================================
# The following resources are commented out as there is no current use case.
# Uncomment and add corresponding variables as needed.
# 以下のリソースは現時点でユースケースがないためコメントアウト。
# 必要に応じてコメントを外し、対応するvariableを追加して使用してください。
# ============================================================================

# [Provider Subcategory]
# English description of what the resource does.
# Japanese contextual description.
# refs: https://registry.terraform.io/providers/hashicorp/...
# Purpose: When and why you would enable this resource.
# 用途: どのような場合にこのリソースを有効にするか。
# Commented out: Why this resource is not currently needed.
# コメントアウト理由: 現時点で不要な理由。
#
# resource "provider_resource_type" "this" {
#   # (Required) Example argument.
#   argument = value
# }
```

#### Guidelines

- **NEVER remove commented-out resource blocks.** They serve as a living reference catalog for future use cases. Even if they appear redundant or duplicated, they are intentionally preserved so the team can quickly find and enable resources without searching provider documentation from scratch.
- Include resources that are commonly used with the service but are not needed for the current use case
- Do NOT include every possible resource — focus on resources that are likely to be needed in the future or are commonly referenced
- Keep the commented-out resource blocks minimal but functional (include key arguments with example values)
- Active resources come first; the commented-out section goes at the end of the file
- When a commented-out resource becomes needed, uncomment it and add corresponding variables

## Variables

### Variable file structure

Variables are organized into scoped files:

| File | Location | Purpose |
| :- | :- | :- |
| `variables_common.tf` | `infra/terraform/shared/` | Cross-provider variables (`common`, `secrets`, `is_ci`, `is_test`) |
| `variables_aws.tf` | `infra/terraform/aws/shared/` | AWS service variables (`s3`, `dynamodb`, `kms`, `github`) |
| `variables_github.tf` | `infra/terraform/github/shared/` | GitHub service variables |

### Variable declaration pattern

Every variable follows this structure:

```hcl
variable "resource_name" {
  description = "Full Service Name (e.g., Amazon Simple Storage Service)"
  sensitive   = false
  nullable    = false

  type = object({
    # ... type definition with optional() defaults
  })

  validation {
    condition     = <validation_expression>
    error_message = "<field>は次のいずれかを指定してください: <valid_values>"
  }

  default = {
    # Populated default showing expected structure (never use {} or [])
    resource_prefix = "example-"
    name_short      = "my-resource"
  }
}
```

- **`description`**: Use the full service name
- **`sensitive`**: Set explicitly (`true` for secrets, `false` for everything else)
- **`nullable`**: Set explicitly
- **`type`**: Use `object()` with `optional()` for complex types
- **`validation`**: Use Japanese error messages matching the existing convention
- **`default`**: Provide a populated default with realistic values — **never use `{}` or `[]`**

### Common variable object

The `common` variable carries cross-cutting context to every module:

```hcl
variable "common" {
  type = object({
    system    = optional(string, "project-a")       # System name
    env       = optional(string, "dev")           # Environment
    provider  = optional(string, "aws")           # Terraform provider
    module    = optional(string, "app")           # Module name
    prefix    = optional(string, "project-a-dev-")   # Resource name prefix
    suffix    = optional(string, "")              # Resource name suffix
    repo_root = optional(string, "~/project-a")      # Repository root path

    github = optional(object({
      org         = optional(string, "my-org")
      repo        = optional(string, "project-a")
      main_branch = optional(string, "dev")
      phase       = optional(string, "IN_ACTIVE_DEVELOPMENT")
    }), {})

    aws = optional(object({
      region           = optional(string, "ap-northeast-1")
      secondary_region = optional(string, "us-east-1")
      default_tags     = optional(object({ ... }), {})
    }), {})

    terraform = optional(object({
      timeouts = optional(object({
        non-prod = optional(object({ ... }), {})
        prod     = optional(object({ ... }), {})
      }), {})
    }), {})
  })

  default = {}
}
```

### Secrets variable

Handle sensitive values through a dedicated `secrets` variable:

```hcl
variable "secrets" {
  description = "全リソース共通で扱うシークレット群を入れるオブジェクト"
  sensitive   = true
  nullable    = true

  type = object({
    github = optional(object({
      token = optional(string, null)
    }), {})
  })

  default = {}
}
```

### Flag variables

Use boolean flag variables for execution context:

```hcl
variable "is_ci" {
  description = "GitHub Actionsでの実行の場合"
  type        = bool
  default     = false
}

variable "is_test" {
  description = "terraform testでの実行の場合"
  type        = bool
  default     = false
}
```

Use `is_test` to skip creating resources that are expensive or slow to delete (e.g., KMS keys with 7-day deletion windows):

```hcl
locals {
  create_kms = !var.is_test
}

resource "aws_kms_key" "sops" {
  for_each = {
    for key in local.keys : key.primary.name_short => key.primary
    if local.create_kms
  }
}
```

### Provider-specific variables

Variables that are used in **resource modules** (`modules/resource/*/`) MUST be defined in the provider-specific variables file (`variables_<provider>.tf`), NOT in module-specific variables files (`variables_<module>.tf`). This is because only `variables_common.tf` and `variables_<provider>.tf` are symlinked to resource modules. Module-specific variables files (e.g., `variables_init.tf`, `variables_sso.tf`) are only symlinked to their corresponding infra modules and root modules.

resource module(`modules/resource/*/`)で使用する変数は、module固有の変数ファイル(`variables_<module>.tf`)ではなく、provider固有の変数ファイル(`variables_<provider>.tf`)に定義する必要があります。これは、resource moduleには`variables_common.tf`と`variables_<provider>.tf`のみがsymlinkされるためです。

For example, `var.s3` and `var.kms` are defined in `variables_aws.tf` (not in module-specific files like `variables_init.tf`) because they are used by resource modules `modules/resource/s3/` and `modules/resource/kms/` respectively.

Group related provider-specific configurations into descriptive variable objects:

```hcl
variable "s3" {
  description = "Amazon Simple Storage Service(Amazon S3)"
  type = object({
    buckets = optional(list(object({
      # (Optional) Resource prefix for naming.
      resource_prefix = optional(string, "s3-")
      # (Required) Short identifier for the bucket. Override for your use case.
      name_short      = optional(string, "my-bucket")
      # (Required) Use case category for the bucket.
      usecase         = optional(string, "general")
      # ... resource-specific attributes with optional() defaults
    })), [
      {
        name_short = "my-bucket"
        usecase    = "general"
      }
    ])
    policy_sets = optional(object({ ... }), {})
  })
}
```

### Default values

The `variables.tf` files in this project serve as **living documentation**. Every variable — including its top-level default and every nested attribute — MUST have a default value. This ensures that anyone reading a variable file can immediately understand the expected structure, see realistic example values, and distinguish which fields have sensible defaults from which fields require user-specific values.

#### `(Optional)` vs `(Required)` attribute descriptions

Every attribute in a variable type definition MUST have a description comment prefixed with `(Optional)` or `(Required)`. The choice depends on the nature of the default value:

| Prefix | Meaning | When to use |
| :- | :- | :- |
| `(Optional)` | The default is a **sensible, production-ready value** | Users can accept this default as-is without overriding it |
| `(Required)` | The default exists **only as a living-document example** | Users MUST provide their own value for their specific use case |

```hcl
# (Optional) Whether all objects should be deleted when the bucket is destroyed.
# Sensible default: true for non-prod is the intended behavior.
force_destroy = optional(object({
  non-prod = optional(bool, true)
  prod     = optional(bool, false)
}), {})

# (Required) Short name for the bucket. Override this for your use case.
# Default is provided as an example for documentation purposes.
name_short = optional(string, "my-bucket")

# (Required) Display name for the group. Override this for your use case.
display_name = optional(string, "Administrators")
```

This convention lets developers quickly distinguish between "I can leave this as-is" (`Optional`) and "I need to set this myself" (`Required`), even though both fields have defaults at the code level.

> [!NOTE]
> This `(Required)` / `(Optional)` convention in variable attributes is **separate** from the same labels used in resource argument comments. In resource blocks, `(Required)` and `(Optional)` reflect the Terraform provider's requirements from the Registry documentation. In variable definitions, they reflect whether the **user** needs to override the default.

#### Attribute-level defaults with `optional()`

Every attribute in a variable's `type` definition MUST use `optional()` with a sensible default value. This applies to **all** fields, including those that are conceptually "required" for the resource to function. Making every field optional allows users to create objects with minimal boilerplate while still producing a valid configuration.

```hcl
# Good: Every attribute has an optional() default, including "required" fields.
# Array default includes an example item (see "Array defaults" below).
groups = optional(list(object({
  # (Required) Short identifier for the group.
  name_short   = optional(string, "admin")
  # (Required) Human-readable name for the group.
  display_name = optional(string, "Administrators")
  # (Optional) Description of the group.
  description  = optional(string, "")
})), [
  {
    name_short   = "admin"
    display_name = "Administrators"
    description  = "Administrator group"
  }
])

# Good: Nested objects also have defaults at every level
force_destroy = optional(object({
  non-prod = optional(bool, true)
  prod     = optional(bool, false)
}), {})

# Bad: Required fields without defaults force users to specify every field
groups = optional(list(object({
  name_short   = string          # Forces user to always provide this
  display_name = string          # Forces user to always provide this
  description  = optional(string, "")
})), [])
```

#### Array defaults

List attributes MUST include example items in their defaults rather than defaulting to empty lists (`[]`). This ensures the variable file demonstrates the expected item structure as living documentation.

```hcl
# Good: Array default includes example items showing the expected structure
buckets = optional(list(object({
  # (Required) Short name for the bucket. Override for your use case.
  name_short = optional(string, "my-bucket")
  # (Optional) Resource prefix for naming.
  resource_prefix = optional(string, "s3-")
  # (Optional) Use case category for the bucket.
  usecase = optional(string, "general")
})), [
  {
    name_short      = "my-bucket"
    resource_prefix = "s3-"
    usecase         = "general"
  }
])

# Bad: Empty array default hides the expected item structure
buckets = optional(list(object({
  name_short      = optional(string, "my-bucket")
  resource_prefix = optional(string, "s3-")
  usecase         = optional(string, "general")
})), [])
```

When array items have attributes that **conflict** with each other (e.g., mutually exclusive settings, or attributes whose valid values depend on other attributes in the same object), default the array to `[]` and add a comment explaining why:

```hcl
# NOTE: Cannot provide a default array item because `hash_key` and `range_key`
# must be consistent with the `attribute` definitions. Each table has a unique
# schema, so no single example would be universally valid.
# デフォルトのアイテムを提供できない理由: hash_keyとrange_keyはattribute定義と
# 整合性が必要で、テーブルごとにスキーマが異なるため。
tables = optional(list(object({
  # (Required) Short name for the table.
  name_short = optional(string, "my-table")
  # (Required) Attribute to use as the hash (partition) key.
  hash_key   = optional(string, "LockID")
  # (Optional) Attribute to use as the range (sort) key.
  range_key  = optional(string, null)
  # NOTE: Conflicting with hash_key/range_key — attribute names and types must match the key definitions.
  # hash_key/range_keyとの整合性が必要: attribute名と型はキー定義と一致させる必要がある。
  attribute = optional(list(object({
    # (Required) Name of the attribute.
    name = optional(string, "LockID")
    # (Required) Type of the attribute (S = String, N = Number, B = Binary).
    type = optional(string, "S")
  })), [])
})), [])
```

Use the conflicting-attributes exception sparingly — most arrays can and should have populated defaults.

#### Top-level `default` block

Every variable MUST provide a top-level `default` block that contains a **complete, realistic example configuration**. This serves as living documentation and allows `terraform plan` to succeed without any `.tfvars` files.

> [!IMPORTANT]
> **Never use `default = {}` or `default = []`** as a top-level default. Every variable MUST have a populated default that demonstrates the expected structure with realistic values. There are **no exceptions** to this rule — even variables whose values are auto-generated from other modules (e.g., `org_account_ids`) or whose type is a simple `map(string)` MUST include example defaults that show the expected key/value structure.

```hcl
# Good: Populated default with realistic example values
default = {
  groups = [
    {
      name_short   = "admin"
      display_name = "Administrators"
      description  = "Administrator group"
    },
    {
      name_short   = "dev"
      display_name = "Developers"
      description  = "Developer group"
    }
  ]
}

# Good: Even simple object variables show realistic structure
default = {
  name_short = "poc"
  cidr_block = "10.0.0.0/16"
}

# Good: Map variables include example entries
default = {
  "product-a-dev" = "123456789012"
}

# Good: List variables include at least one example item
default = [
  {
    name  = "APP_ENV"
    value = "dev"
  }
]

# Bad: Empty default relies solely on attribute-level defaults
default = {}

# Bad: Empty list hides the expected item structure
default = []
```

#### Cross-reference defaults

When a default references identifiers from other variables (e.g., account names, OU names), prefer using direct IDs or self-contained values to avoid runtime resolution errors:

```hcl
# Good: Uses target_account_id directly — no dependency on org_account_ids at plan time
account_assignments = [
  {
    permission_set_name_short = "admin"
    principal_name_short      = "admin"
    target_account_id         = "123456789012"
  }
]

# Caution: Uses target_account_name_short — requires org_account_ids to be populated,
# which may not be available when using defaults alone
account_assignments = [
  {
    permission_set_name_short = "admin"
    principal_name_short      = "admin"
    target_account_name_short = "product-a-dev"
  }
]
```

This is particularly important when `locals` blocks resolve cross-references eagerly (e.g., `coalesce()` or map lookups) — using name-based references in defaults can cause plan-time errors if the referenced map is empty.

#### General rules

- **Never use `default = {}` or `default = []`**: Every variable's top-level `default` block MUST contain populated, realistic values — no empty objects or arrays. This applies to all variable types including `map(string)`, `object({})`, and `list(object({}))`. There are no exceptions to this rule
- **Every attribute gets a default**: All attributes at every nesting level MUST use `optional()` with a default. No bare `string`, `bool`, or `number` types
- **Never use `null` defaults without justification**: Use the zero value for the type (`""`, `0`, `false`, `[]`, `{}`) instead of `null`. If `null` is required (mutually exclusive fields, semantic not-configured, fallback, sensitive tokens, irreversible operations), add a `# NOTE: null` comment. See [Avoiding `null` defaults](#avoiding-null-defaults)
- **Every array gets populated defaults**: List attributes should default to a list with at least one example item, not `[]`. Only use `[]` when conflicting attributes make a universal example impossible (and add a comment explaining why)
- **Label defaults correctly**: Use `(Optional)` for sensible defaults and `(Required)` for example-only defaults in attribute description comments
- **Define prod/non-prod defaults inline** in the variable type definition rather than in separate files
- **Use example values from `.sample` files** (e.g., `secrets.users.sops.yml.sample`, `accounts.yml.sample`) as defaults to maintain consistency
- **Update tests** when changing defaults — the `unit_test_*_default_values` test should validate the actual default values, not just check for empty lists

#### Avoiding `null` defaults

Every `optional()` attribute MUST have an explicit, non-`null` default value unless there is a documented reason for `null`. Implicit `null` (omitting the second argument to `optional()`) is also prohibited — always provide an explicit default.

`optional()`属性には、nullの正当な理由が文書化されていない限り、必ず明示的な非null値をデフォルトとして指定すること。`optional()`の第2引数を省略する暗黙的なnullも禁止 — 常に明示的なデフォルトを指定する。

Use the appropriate zero value for the type:

| Type | Default instead of `null` |
| :- | :- |
| `string` | `""` |
| `number` | `0` |
| `bool` | `false` |
| `list(...)` / `set(...)` | `[]` |
| `map(...)` | `{}` |
| `object({...})` | `{}` |

```hcl
# Good: Explicit non-null defaults
description      = optional(string, "")
topics           = optional(list(string), [])
variables        = optional(map(string), {})
repository_keys  = optional(set(string), [])

# Bad: null defaults without justification
description = optional(string, null)
topics      = optional(list(string))       # implicit null — missing 2nd argument
variables   = optional(map(string))        # implicit null — missing 2nd argument
```

**Accepted exceptions** — when `null` is justified, add a `# NOTE: null` comment (bilingual) explaining why:

| Exception | Example | Reason |
| :- | :- | :- |
| **Mutually exclusive fields** | `managed_policy_arn` vs `customer_managed_policy` | Only one should be set; `null` means "not using this option" |
| **Semantic "not configured"** | `inline_policy`, `relay_state` | `null` means "skip this feature entirely"; an empty string would be invalid (e.g., invalid JSON, invalid URL) |
| **Fallback to computed value** | `subdomain_prefix`, `repository.name` | `null` triggers a fallback (e.g., derive from `var.common.env` or keep current name) |
| **Sensitive tokens** | `secrets.github.token` | `null` means "not provided"; provider falls back to environment variables |
| **Irreversible operations** | `portal_alias` | Setting a value is permanent; `null` safely avoids unintended changes |

```hcl
# Good: null with justification comment
# NOTE: null means "do not set a portal alias". This is an irreversible operation in AWS.
# NOTE: nullは「ポータルエイリアスを設定しない」を意味する。AWSでの不可逆操作のため。
portal_alias = optional(string, null)

# NOTE: null because mutually exclusive with customer_managed_policy. Set one or the other, not both.
# NOTE: customer_managed_policyと排他のためnull。どちらか一方のみを設定する。
managed_policy_arn = optional(string, null)

# Bad: null without explanation
portal_alias = optional(string, null)
```

### Validations

Add validation blocks for enum-like fields. Use Japanese error messages matching the existing convention:

```hcl
validation {
  condition = alltrue([
    for bucket in var.s3.buckets : contains([
      "DeliveryTime",
      "EventTime",
    ], bucket.access_log.partition_date_source)
  ])
  error_message = "s3.partition_date_sourceは次のいずれかを指定してください: DeliveryTime, EventTime"
}
```

## Environment-specific configuration

### Production vs non-production pattern

Use `prod` and `non-prod` as keys for environment-specific settings. Default to treating any environment that is not `prod` as `non-prod`:

```hcl
# In resource definitions - use lookup with prod/non-prod
force_destroy = lookup(
  each.value.force_destroy,
  var.common.env == "prod" ? "prod" : "non-prod",
  false
)

deletion_protection_enabled = lookup(
  each.value.deletion_protection_enabled,
  var.common.env == "prod" ? "prod" : "non-prod",
  true
)
```

- **Define both values when they differ**: If the values for `prod` and `non-prod` are different, define both explicitly in the variable defaults
- **Skip dual definitions when values match**: If the value is the same regardless of environment, use a single setting without the `prod`/`non-prod` pattern
- **Non-production favors permissiveness**: In `dev`, `stg`, `sdbx`, use options that allow easier development and testing (e.g., `force_destroy = true`)
- **Production favors protection**: In `prod`, use restrictive settings (e.g., `deletion_protection = true`, longer timeouts)

### Timeouts

Every resource should have configurable timeouts with separate `prod` and `non-prod` defaults:

```hcl
timeouts = optional(object({
  non-prod = optional(object({
    create = optional(string, "10m")
    update = optional(string, "20m")
    delete = optional(string, "5m")
  }), {})
  prod = optional(object({
    create = optional(string, "60m")
    update = optional(string, "60m")
    delete = optional(string, "60m")
  }), {})
}), {})
```

In resource blocks:

```hcl
timeouts {
  create = each.value.timeouts[var.common.env == "prod" ? "prod" : "non-prod"].create
  update = each.value.timeouts[var.common.env == "prod" ? "prod" : "non-prod"].update
  delete = each.value.timeouts[var.common.env == "prod" ? "prod" : "non-prod"].delete
}
```

## Tags

### Required tags

Every taggable resource MUST include these resource-level tags:

```hcl
tags = {
  Name      = each.value.name        # Full resource name
  NameShort = each.value.name_short   # Short identifier
}
```

### Default tags via provider

The AWS provider applies default tags to all resources automatically. These are configured in the shared `provider.tf` and populated by Terragrunt:

| Tag | Value | Description |
| :- | :- | :- |
| `ManagedBy` | `terraform` | Tool managing the resource |
| `CreatedAt` | `timestamp()` | Creation timestamp |
| `CreatedDate` | `YYYY-MM-DD` | Creation date |
| `SystemName` | `project-a` | System name |
| `Env` | `dev`, `prod`, etc. | Environment |
| `Org` | GitHub organization | Organization name |
| `Repo` | Repository name | Repository name |
| `Region` | AWS region | Deployment region |

### Lifecycle ignores for tags

Always ignore timestamp tags in lifecycle blocks to prevent unnecessary drift:

```hcl
lifecycle {
  ignore_changes = [
    tags["CreatedAt"],
    tags["CreatedDate"]
  ]
}
```

- **Use CamelCase for tags**: AWS services (e.g., VPC) use `Name` tag for display in the Management Console. Maintain CamelCase for consistency across all tags

## Terragrunt configuration

### Design philosophy

Terragrunt serves as a **thin orchestration layer** — it handles the repetitive plumbing (backend, versions, symlinks, variable injection) so that every module directory looks and behaves like standard Terraform. The design balances two goals:

1. **Keep things DRY** — eliminate boilerplate that is identical across every environment and module. When a value or file is the same everywhere, define it once and distribute it automatically.
2. **Keep things simple** — avoid "magic" abstractions. Modules should still look like normal Terraform when you open them in an editor. Shared files arrive via plain symlinks (not code generation or deep inheritance chains), so `terraform validate`, linters, and IDE autocompletion all work out of the box.

Key design decisions:

| Decision | Rationale |
| :- | :- |
| **Derive context from directory paths** | Environment, module name, and provider are inferred from the invocation path (`<provider>/environments/<env>/<module>/`). Adding a new environment or module requires no changes to `root.hcl` — just create the directory and a minimal `terragrunt.hcl`. |
| **Symlinks over code generation** | Symlinks are transparent (`ls -la` shows the source), work with IDEs/linters, and propagate changes instantly — no regeneration step needed. Simpler to reason about than Terragrunt's deep merge or multiple include chains. |
| **Minimal code generation** | Only `versions.tf` (which has provider-specific version pins) and `import.tf` (which has conditional import blocks based on runtime checks) are generated from templates. Everything else is a symlink or a plain file. |
| **Single `var.common` input object** | Instead of scattering `var.env`, `var.system`, `var.prefix` across dozens of variable declarations, one `common` object carries all shared context. This keeps module interfaces clean and guarantees consistency. |
| **Terragrunt bootstraps, Terraform manages** | The S3 tfstate bucket is auto-created by Terragrunt on first init, then imported into the `init` module and managed by Terraform with full hardening (versioning, encryption, access logging). |

The goal is: **a developer adding a new module should only need to write the actual resource definitions.** Everything else — backend, providers, common variables, common locals, common data sources — is handled automatically.

### Terragrunt file inventory

All `.hcl` files in the project and their roles:

| File | Location | Purpose |
| :- | :- | :- |
| `root.hcl` | `infra/terraform/shared/` | Central configuration: derives context, manages symlinks, generates `versions.tf`, configures S3 backend, passes `common` inputs |
| `root_<provider>.hcl` | `infra/terraform/<provider>/shared/` | Provider-specific extension: adds provider-specific locals, inputs, secrets, and `import.tf` generation |
| `terragrunt.hcl` (environment) | `infra/terraform/<provider>/environments/<env>/<module>/` | Root module entry point: includes `root.hcl` (and optionally `root_<provider>.hcl`), adds module-specific locals and `import.tf` generation |
| `terragrunt.hcl` (infra module) | `infra/terraform/<provider>/modules/<module>/` | Marker file: tells Terragrunt where to find test files and run `terragrunt hcl validate --inputs` |
| `terragrunt.hcl` (repo root) | `infra/terraform/` | Marker file: defines the Terragrunt project root for directory traversal |

### Root configuration (`root.hcl`)

The `root.hcl` in `infra/terraform/shared/` is the single source of truth for all Terragrunt-managed modules. It provides:

| Section | What it does |
| :- | :- |
| **Derived context** | Parses the invocation directory path to extract `env`, `module`, `tf_provider`, and computes `prefix`/`suffix` for resource naming |
| **Repository metadata** | Fetches repo name, org, and main branch via `gh` CLI |
| **Tool versions** | Reads Terraform/Terragrunt/provider versions from environment variables (set via `.env.tool-versions`) |
| **Provider config** | AWS account ID, region, secondary region; GitHub OIDC settings |
| **Backend config** | S3 bucket name and key prefix for per-module state isolation (`<provider>/<env>/<module>/terraform.tfstate`) |
| **Relative paths** | Pre-computes all relative paths needed by symlink hooks (portability — no absolute paths in symlinks) |
| **Common inputs** | Assembles the `var.common` object with system, env, prefix, suffix, GitHub metadata, and AWS default tags |
| **Version constraints** | Enforces Terraform and Terragrunt version bounds |
| **Remote state** | Configures S3 backend; skips bucket hardening (delegated to Terraform's `init` module) |
| **Generated `versions.tf`** | Renders provider-specific version pins from `.tftpl` template into both root module and infra module |
| **Symlink hooks** | Creates symlinks for all shared `.tf` files (variables, locals, data, provider) into root and infra module directories |
| **CLI defaults** | Adds `-lock-timeout=5m` and `-input=false` to all relevant Terraform commands |

When adding new functionality to `root.hcl`, follow the existing pattern: compute values in `locals`, expose them to modules via `inputs`, and add section comments explaining the "why" (not just the "what").

### Provider-specific root (`root_<provider>.hcl`)

Provider-specific roots extend `root.hcl` with additional configuration that only applies to one provider. They follow a consistent pattern:

```hcl
include "root" {
  path   = "${get_repo_root()}/infra/terraform/shared/root.hcl"
  expose = true
}

locals {
  # Provider-specific locals (secrets, import flags, etc.)
}

inputs = {
  # Provider-specific inputs (secrets, provider-specific variables)
}

# Provider-specific generate blocks (e.g., import.tf)
generate "import_tf_from_provider_shared_to_infra_module" {
  # ...
}
```

Key characteristics:

- **Always include `root.hcl`** with `expose = true` to access its computed locals
- **Reference root locals** via `include.root.locals.<name>` (e.g., `include.root.locals.root_module`, `include.root.locals.tf_provider`)
- **Handle secrets** — decrypt sops-encrypted files and pass secrets through `inputs`
- **Generate `import.tf`** — conditionally import existing resources based on runtime checks
- Keep provider-specific roots **focused** — they should only contain what genuinely differs per provider

### Environment root module (`terragrunt.hcl`)

Each root module under `environments/<env>/<module>/` has a `terragrunt.hcl` that serves as the entry point. There are three patterns depending on complexity:

**Pattern 1: Simple include (AWS modules)**

Most AWS modules only need `root.hcl` plus module-specific `import.tf` generation:

```hcl
include "root" {
  path   = "${get_repo_root()}/infra/terraform/shared/root.hcl"
  expose = true
}

locals {
  # Module-specific runtime checks (e.g., does this S3 bucket exist?)
}

generate "import_tf_from_provider_shared_to_infra_module" {
  path      = "${include.root.locals.root_module}/import.tf"
  if_exists = "overwrite_terragrunt"
  contents  = templatefile("...", { ... })
}
```

**Pattern 2: Self-contained (GitHub modules)**

GitHub modules include only `root.hcl` and define all provider-specific logic (locals, inputs, generate blocks) inline:

```hcl
include "root" {
  path   = "${get_repo_root()}/infra/terraform/shared/root.hcl"
  expose = true
}

locals {
  # GitHub-specific locals defined inline
}

inputs = {
  secrets = {
    github = {
      token = get_env("CI", "false") == "true" ? get_env("GITHUB_TOKEN") : run_cmd("--terragrunt-quiet", "gh", "auth", "token")
    }
  }
  # Additional inputs as needed
}

terraform {
  source = "${get_repo_root()}//infra/terraform/${include.root.locals.tf_provider}/environments/${include.root.locals.env}/${include.root.locals.module}"
}
```

**Pattern 3: Module with custom hooks**

Some modules add custom `after_hook` blocks for post-apply actions:

```hcl
include "root" {
  path   = "${get_repo_root()}/infra/terraform/shared/root.hcl"
  expose = true
}

terraform {
  source = "${get_repo_root()}//infra/terraform/..."

  after_hook "export_accounts_yml" {
    commands     = ["apply"]
    execute      = ["bash", "-c", "'${get_repo_root()}/scripts/bash/terraform/export_accounts_yml.sh' ..."]
    run_on_error = false
  }
}
```

Guidelines for environment root module `terragrunt.hcl`:

- **Always include `root.hcl`** with `expose = true`
- **Keep module-specific logic minimal** — runtime checks for imports, custom post-apply hooks
- **Use `include.root.locals.*`** to reference computed values instead of re-deriving them
- **Do not duplicate** shared configuration that `root.hcl` already provides
- When creating a new root module, start by copying a similar existing one

### Infra module marker (`terragrunt.hcl`)

Infra modules (`modules/<module>/`) contain a minimal `terragrunt.hcl` that acts as a marker file:

```hcl
# This file is placed here to tell terragrunt where to run
# `terragrunt hcl validate --inputs` and find terraform test files.
# root terragrunt.hcl is placed in: infra/terraform/shared/root.hcl
```

This file exists solely so that:
- `terragrunt hcl validate --inputs` can locate the module and validate its inputs
- Terragrunt knows where to find `tests/` directories for `terraform test`
- Developers can see at a glance that the module is managed by Terragrunt

Do **not** add configuration to infra module marker files. All shared configuration flows through `root.hcl` and the root module's `terragrunt.hcl`.

### Inputs pattern

Pass values from Terragrunt to terraform through the `inputs` block in `root.hcl`:

```hcl
inputs = {
  common = {
    system    = local.system
    env       = local.env
    provider  = local.tf_provider
    module    = local.module
    prefix    = local.prefix
    suffix    = local.suffix
    repo_root = local.repo_root
    github    = { ... }
    aws       = merge(local.aws, { default_tags = { ... } })
  }
  is_ci = local.is_ci
}
```

### Generated files

Terragrunt generates files using `generate` blocks. Generated files are used **only when the content genuinely varies** per provider or per module — everything else uses symlinks.

| File | Generated by | Template source | Where placed |
| :- | :- | :- | :- |
| `versions.tf` | `root.hcl` | `<provider>/shared/templatefile/versions.tf.tftpl` | Root module + infra module |
| `import.tf` | `root_<provider>.hcl` or environment `terragrunt.hcl` | `<provider>/shared/templatefile/<module>/import.tf.tftpl` | Root module |
| `backend.tf` | `remote_state` block in `root.hcl` | (inline) | Root module |

- **`versions.tf`** needs generation (not symlinks) because it contains provider-specific version pins that differ between `aws/` and `github/`. A single `.tftpl` template is rendered with the current versions from `.env.tool-versions`
- **`import.tf`** needs generation because import blocks are conditional — they depend on runtime checks (e.g., "does this S3 bucket already exist?", "does an AWS Organization already exist?"). Each module that needs imports has its own template at `<provider>/shared/templatefile/<module>/import.tf.tftpl`
- **`backend.tf`** is generated by Terragrunt's `remote_state` block with the computed S3 bucket name and key path

All generated files use `if_exists = "overwrite_terragrunt"` so they are refreshed on every `terragrunt init`.

### Symlink hooks

Symlinks are the **primary mechanism for eliminating boilerplate** in this project. Instead of duplicating files like `variables_common.tf` across every module, a single source file is symlinked into every directory that needs it.

Why symlinks instead of code generation or copy:
- **Transparent**: `ls -la` shows exactly where a file comes from
- **IDE-friendly**: autocompletion, linters, and `terraform validate` all work because the files are real `.tf` files
- **Instant propagation**: edit the source once and every module picks up the change — no regeneration step needed
- **Simple**: easier to reason about than Terragrunt's deep merge or include chains

Symlink hooks in `root.hcl` follow this pattern:

```hcl
terraform {
  after_hook "symlink_<file>_from_<source>_to_<target>" {
    commands = ["terragrunt-read-config"]
    execute = [
      "bash", "-c",
      "ln -sf '<relative_path_to_source>' '<target_path>' >/dev/null 2>&1"
    ]
  }
}
```

All hooks:
- Run on `terragrunt-read-config` (early, before any terraform command)
- Use `ln -sf` (force-create, overwrite existing symlinks)
- Suppress output (`>/dev/null 2>&1`) because some targets may not exist yet for newly scaffolded modules
- Use **relative paths** (not absolute) so the repository is portable across machines

The mapping of source files to targets:

| Source file | Symlinked to |
| :- | :- |
| `shared/variables_common.tf` | Root module + infra module + resource modules |
| `shared/locals_common.tf` | Root module + infra module |
| `shared/data_common.tf` | Root module + infra module |
| `<provider>/shared/variables_<provider>.tf` | Root module + infra module + resource modules |
| `<provider>/shared/variables_<module>.tf` | Root module + infra module (if the file exists) |
| `<provider>/shared/provider.tf` | Root module + infra module |
| `<provider>/shared/templatefile/<module>/main.tf.tftpl` | Root module (as `main.tf`) |

Resource modules are handled by an external shell script (`scripts/bash/terraform/symlink_shared_tf_files_to_resource_modules.sh`) because they live at variable depths under `modules/resource/` and need recursive discovery.

> [!IMPORTANT]
> Never create these files manually in module directories. They are managed by Terragrunt symlink hooks and will be overwritten on every `terragrunt init`.

### Conditional import pattern

Some resources are created outside of Terraform (e.g., Terragrunt auto-creates the S3 tfstate bucket, or a GitHub repository already exists) and need to be imported into Terraform state. The project handles this with a **check-then-import** pattern that spans three files:

**1. Environment `terragrunt.hcl` — runtime existence checks**

The environment's `terragrunt.hcl` uses `run_cmd` to check whether a resource already exists at plan time. Each check returns `"true"` or `"false"` as a string and, when the resource exists, also fetches its ID for the import block:

```hcl
locals {
  # Check if the S3 tfstate bucket already exists (e.g., auto-created by Terragrunt)
  s3_bucket_tfstate_exists = run_cmd(
    "--terragrunt-quiet", "bash", "-c",
    "[[ -n $(aws s3api head-bucket --bucket '${include.root.locals.tfstate_backend_s3_name}' 2>/dev/null && echo exists) ]] && echo true || echo false"
  )

  # Check if the GitHub OIDC provider already exists
  github_oidc_provider_exists = run_cmd(
    "--terragrunt-quiet", "bash", "-c",
    "[[ -n $(aws iam list-open-id-connect-providers --query '...' --output text 2>/dev/null) ]] && echo true || echo false"
  )

  # Fetch the OIDC provider ARN (empty string if it doesn't exist)
  iam_openid_connect_provider_github_id = run_cmd(
    "--terragrunt-quiet", "bash", "-c",
    "aws iam list-open-id-connect-providers --query '...' --output text 2>/dev/null | grep -v '^None$' || true"
  )
}
```

**2. Environment `terragrunt.hcl` — pass results to template**

The existence check results and resource IDs are passed to the `import.tf.tftpl` template via the `generate` block:

```hcl
generate "import_tf_from_provider_shared_to_infra_module" {
  path      = "${include.root.locals.root_module}/import.tf"
  if_exists = "overwrite_terragrunt"
  contents = templatefile(".../import.tf.tftpl", {
    tfstate_backend_s3_name               = include.root.locals.tfstate_backend_s3_name
    s3_bucket_tfstate_exists              = local.s3_bucket_tfstate_exists
    github_oidc_provider_exists           = local.github_oidc_provider_exists
    iam_openid_connect_provider_github_id = local.iam_openid_connect_provider_github_id
  })
}
```

**3. `import.tf.tftpl` — conditional import blocks**

The template uses `%{~ if ... ~}` directives to emit `import` blocks only when the resource exists. This means `terraform plan` produces a clean import on the first run and no-ops afterward:

```hcl
%{~ if s3_bucket_tfstate_exists == "true" ~}

# [S3 (Simple Storage)]
import {
  to = module.init.module.s3.aws_s3_bucket.this["tfstate"]
  id = "${tfstate_backend_s3_name}"
}

%{~ endif ~}

%{~ if github_oidc_provider_exists == "true" ~}

# [IAM (Identity & Access Management)]
import {
  to = module.init.aws_iam_openid_connect_provider.github
  id = "${iam_openid_connect_provider_github_id}"
}

%{~ endif ~}
```

This pattern is used in multiple modules:

| Module | What is checked | What is imported |
| :- | :- | :- |
| `init` (all envs) | S3 tfstate bucket exists? OIDC provider exists? | `aws_s3_bucket`, `aws_iam_openid_connect_provider` |
| `org` (management) | AWS Organization exists? | `aws_organizations_organization` |
| `sops` | KMS key alias exists? | `aws_kms_key`, `aws_kms_alias`, (optionally) `aws_kms_replica_key` |
| `repository` (GitHub) | Import self flag enabled? | `github_repository`, `github_repository_collaborators` |

Guidelines for the conditional import pattern:

- **Always use `run_cmd` with error suppression** (`2>/dev/null`, `|| true`) so that checks don't fail on first deploy when resources don't exist yet
- **`run_cmd` is always evaluated** — even inside ternary expressions. Handle errors in the bash command itself, not with HCL conditionals
- **Keep import templates under `<provider>/shared/templatefile/<module>/`** — each module that needs conditional imports has its own `import.tf.tftpl` alongside its `main.tf.tftpl` (e.g., `init/import.tf.tftpl`, `org/import.tf.tftpl`, `sops/import.tf.tftpl`)
- **Run `terragrunt init`** after changing import templates to regenerate `import.tf` before running `plan` or `apply`

### Template files (`*.tftpl`)

Template files live under `<provider>/shared/templatefile/` and are rendered by Terragrunt `generate` blocks. They use Terraform's `templatefile()` function with `${}` interpolation and `%{~ if ~}` directives.

File inventory:

| Template | Purpose | Rendered to |
| :- | :- | :- |
| `versions.tf.tftpl` | Provider version pins (differs per provider) | `versions.tf` in root module + infra module |
| `<module>/main.tf.tftpl` | Module call with variable passthrough | `main.tf` in root module (via symlink) |
| `<module>/import.tf.tftpl` | Conditional resource imports (e.g., `init/import.tf.tftpl`, `org/import.tf.tftpl`, `sops/import.tf.tftpl`) | `import.tf` in root module |

**`versions.tf.tftpl`** — one per provider, pins all required provider versions. The same template is rendered into both the root module and infra module so they always have matching version constraints:

```hcl
terraform {
  required_version = "~> ${terraform_version}"
  required_providers {
    aws = {
      source  = "hashicorp/aws"
      version = "~> ${terraform_provider_main_version}"
    }
    # ... utility providers (local, null, random, external, assert)
  }
}
```

**`<module>/main.tf.tftpl`** — the root module's `main.tf` is a simple passthrough that calls the infra module and forwards variables. This is symlinked (not generated) into the root module directory:

```hcl
module "init" {
  source = "../../../modules/init"

  common  = var.common
  secrets = var.secrets
  is_ci   = var.is_ci
  is_test = var.is_test

  s3     = var.s3
  github = var.github
}
```

Guidelines for template files:

- **Use `.tftpl` extension** — this prevents linters and editors from treating them as valid `.tf` files (which they aren't until rendered)
- **Keep templates minimal** — they should contain only what varies per module/environment. Static content belongs in shared `.tf` files (via symlinks)
- **Include the standard header comment** in import templates: `# imports need to be in root module` with a `refs:` link to the Terraform import documentation

#### `import.tf.tftpl` formatting rules

Every `import.tf.tftpl` file must follow this structure:

**1. Standard header** — three lines, always present:

```hcl
# imports need to be in root module
# refs: https://developer.hashicorp.com/terraform/language/import
# NOTE: run `terragrunt init` to generate all terragrunt files after making changes and before running `terragrunt plan` or `terragrunt apply`
```

**2. Category comment before each import block** — use the same `# [Section Header]` as the original resource definition (e.g., `# [Repository]`, `# [Organizations]`, `# [KMS (Key Management)]`). When multiple imports share the same category, use the comment once for the group:

```hcl
# [Organization Settings]
import {
  to = module.org.github_organization_settings.this
  id = var.common.github.org
}

# [Actions Organization Workflow Permissions]
import {
  to = module.org.github_actions_organization_workflow_permissions.this
  id = var.common.github.org
}
```

**3. Always have blank lines between import blocks** — every import block must be separated from adjacent content (other import blocks, template directives, or category comments) by a blank line:

```hcl
# Good — blank lines between blocks
# [S3 (Simple Storage)]
import {
  to = module.init.module.s3.aws_s3_bucket.this["tfstate"]
  id = "${tfstate_backend_s3_name}"
}

# [IAM (Identity & Access Management)]
import {
  to = module.init.aws_iam_openid_connect_provider.github
  id = "${iam_openid_connect_provider_github_id}"
}
```

```hcl
# Bad — missing blank line between blocks, missing category comments
import {
  to = module.init.module.s3.aws_s3_bucket.this["tfstate"]
  id = "${tfstate_backend_s3_name}"
}
import {
  to = module.init.aws_iam_openid_connect_provider.github
  id = "${iam_openid_connect_provider_github_id}"
}
```

**4. Template directives spacing** — `%{~ if ~}` and `%{~ endif ~}` should have blank lines around them to keep generated output clean:

```hcl
%{~ if s3_bucket_tfstate_exists == "true" ~}

# [S3 (Simple Storage)]
import {
  to = module.init.module.s3.aws_s3_bucket.this["tfstate"]
  id = "${tfstate_backend_s3_name}"
}

%{~ endif ~}
```

### Shared `.tf` files

These files are the single source of truth for configuration that is identical across all modules. They are symlinked (not copied) into every module directory by Terragrunt hooks.

**Cross-provider files** (in `infra/terraform/shared/`):

| File | Purpose |
| :- | :- |
| `variables_common.tf` | Declares `var.common`, `var.secrets`, `var.is_ci`, `var.is_test` — the variables every module receives |
| `locals_common.tf` | Common computed values (e.g., `local.common.aws_account_id` from data sources) |
| `data_common.tf` | Common data sources (`aws_caller_identity`, `aws_region`, `aws_availability_zones`) |

**Provider-specific files** (in `infra/terraform/<provider>/shared/`):

| File | Purpose |
| :- | :- |
| `provider.tf` | Provider configuration (region, default tags for AWS; token, owner for GitHub) |
| `variables_<provider>.tf` | Provider-specific resource variables (e.g., `var.s3`, `var.dynamodb`, `var.kms` for AWS) |
| `variables_<module>.tf` | Module-specific variables when a module has unique variable needs (e.g., `variables_org.tf`, `variables_sso.tf`) |

Every shared `.tf` file includes a header comment explaining that it is distributed via symlinks:

```hcl
# 当ファイルはterragruntコマンド実行時にinfra moduleとresource moduleとroot moduleに
# symbolic linkが作成されるため、手動でコピーして用意する必要はありません
# これにより、オリジナルのファイルの変更が常に全てのmoduleに反映されます
```

Guidelines:

- **Edit only the source file** — never edit a symlink target directly (changes would be lost on next `terragrunt init`)
- **Keep shared files focused** — a shared file should contain only what every module genuinely needs. Module-specific variables belong in `variables_<module>.tf`
- **Resource module variables must be in `variables_<provider>.tf`** — variables referenced by resource modules (`modules/resource/*/`) must be defined in the provider-specific variables file (e.g., `variables_aws.tf`), not in module-specific files (e.g., `variables_init.tf`). Only `variables_common.tf` and `variables_<provider>.tf` are symlinked to resource modules

### Resource module symlink script

Resource modules (`modules/resource/<type>/`) need the same shared files as infra modules, but they live at variable directory depths and can't be enumerated statically in `root.hcl`. An external shell script handles this:

```
scripts/bash/terraform/symlink_shared_tf_files_to_resource_modules.sh <provider> <repo_root>
```

The script:
1. Finds all directories under `modules/resource/` that contain `.tf` files (excluding `tests/`)
2. For each directory, creates symlinks to: `variables_common.tf`, `locals_common.tf`, `data_common.tf`, `variables_<provider>.tf`, `provider.tf`
3. Uses relative paths for portability

This script is called by a Terragrunt `after_hook` in `root.hcl` on every `terragrunt-read-config` event. Adding a new resource module requires no configuration changes — just create the directory with a `.tf` file and the symlinks will be created automatically on the next `terragrunt init`.

### Bash scripts for data transformation

When Terragrunt needs to process external data (parse files, transform formats, query APIs), **use bash scripts** rather than chaining HCL built-in functions. Bash and tools like `jq`/`yq`/`sed` are purpose-built for text processing; HCL is not.

**Use bash scripts when:**

| Scenario | Why |
| :- | :- |
| **Parsing non-HCL files** (`.env`, `.yml`, `.json`, `.csv`) | HCL's `file()` + `split()` + `regex` chains are fragile and hard to read. `jq`/`yq`/`sed` are designed for this. |
| **Multi-step string manipulation** | When parsing requires filtering lines, stripping prefixes, handling edge cases (comments, quotes, `export`), bash is more expressive and maintainable. |
| **Reusability across modules** | A bash script can be called from any `terragrunt.hcl` with `run_cmd`. Complex HCL logic in `locals` must be duplicated if needed elsewhere. |
| **Testability** | Bash scripts can be tested independently from the command line. HCL locals can only be validated by running terragrunt. |
| **Post-apply side effects** | Exporting terraform outputs to external files (YAML, .env) — use `after_hook` with a script. |

**Keep logic in HCL/Terragrunt when:**

| Scenario | Example |
| :- | :- |
| **Simple value lookups** | `get_env("FOO", "default")`, `run_cmd("gh", "auth", "token")` |
| **Path computations** | `get_repo_root()`, `get_path_to_repo_root()`, `realpath` |
| **Simple conditionals** | `condition ? value_a : value_b` |
| **Terragrunt built-ins** | `include.root.locals.*`, `get_env()`, `find_in_parent_folders()` |

**Pattern: `run_cmd` + `jsondecode` for data input**

For scripts that produce structured data consumed by Terragrunt `locals` or `inputs`, use `run_cmd` with `jsondecode`:

```hcl
locals {
  # Parse .env file to HCL map via bash script + jq
  github_variables = jsondecode(run_cmd(
    "--terragrunt-quiet",
    "bash",
    "-c",
    "'${get_repo_root()}/scripts/bash/terraform/parse_env_to_json.sh' '${get_repo_root()}/.env.github-actions-variables'"
  ))
}
```

Scripts used with this pattern must:

- **Output only JSON to stdout** — this is the value `jsondecode` receives. All logging must go to stderr (`log::warn`, `log::error` — never `log::info` which writes to stdout)
- **Return valid JSON for empty/missing input** — output `{}` or `[]` instead of failing, so Terragrunt can always parse the result
- **Use `--terragrunt-quiet`** — suppresses Terragrunt's own output so only the script's stdout is captured

**Pattern: `after_hook` for data output**

For scripts that export terraform outputs to external files after `apply`, use `after_hook`:

```hcl
terraform {
  after_hook "export_accounts_yml" {
    commands     = ["apply"]
    execute      = ["bash", "-c", "'${get_repo_root()}/scripts/bash/terraform/<script>.sh' '<args>'"]
    run_on_error = false
  }
}
```

**Script conventions:**

All terraform-related bash scripts live in `scripts/bash/terraform/` and follow the project's [bash conventions](../scripts/bash/):

- Bash strict mode (`set -Eeuo pipefail`, `shopt -s failglob nullglob`)
- Source `lib/log.sh` and `lib/validations.sh`
- `main()` + `if [[ "${BASH_SOURCE[0]}" == "${0}" ]]; then main "${@}"; fi` pattern
- Function documentation with Arguments, Returns, and Errors sections

## Testing

### Test file structure

Tests live in a `tests/` directory within each infra module:

```
modules/<module>/tests/
├── <resource>.unit.tftest.hcl    # Unit tests for each resource group
└── test.auto.tfvars              # Shared test variables
```

### Test naming conventions

- **Test files**: `<resource_group>.unit.tftest.hcl`
  - e.g., `s3.unit.tftest.hcl`, `dynamodb.unit.tftest.hcl`, `kms.unit.tftest.hcl`
- **Test run blocks**: `unit_test_<resource>_<description>`
  - e.g., `unit_test_s3_default_values`, `unit_test_dynamodb_prod_table_defaults`

### Test variables (`test.auto.tfvars`)

Provide shared test variables through `test.auto.tfvars`:

```hcl
defaults = {
  error_message = "The value is not as expected."
  common = {
    # Use an obvious suffix so leftover resources are identifiable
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
  }
}
```

### Test patterns

Use `command = plan` for unit tests to validate resource configuration without creating resources:

```hcl
run "unit_test_s3_default_values" {
  command = plan

  variables {
    is_test = true
    common  = var.defaults.common
  }

  # Test resource naming convention
  assert {
    condition     = local.buckets[index(local.buckets[*].name_short, "tfstate")].resource_prefix == "s3-"
    error_message = "resource_prefix should default to 's3-'"
  }
}
```

Test both default values and environment-specific overrides:

```hcl
# Test non-prod defaults
run "unit_test_dynamodb_table_defaults" {
  command = plan

  variables {
    is_test = true
    common  = var.defaults.common
  }

  assert {
    condition     = aws_dynamodb_table.this["tfstate-lock"].deletion_protection_enabled == false
    error_message = "deletion_protection_enabled should default to false for non-prod"
  }
}

# Test prod overrides
run "unit_test_dynamodb_prod_table_defaults" {
  command = plan

  variables {
    is_test = true
    common = merge(var.defaults.common, {
      env    = "prod"
      prefix = "project-a-prod-"
      aws    = { default_tags = { Env = "prod" } }
    })
  }

  assert {
    condition     = aws_dynamodb_table.this["tfstate-lock"].deletion_protection_enabled == true
    error_message = "Default deletion_protection_enabled for prod should be true"
  }
}
```

### Testability guidelines

- **Use `-delete-me` suffix**: Set `var.common.suffix = "-delete-me"` in tests so leftover resources from failed test runs are easily identifiable and deletable
- **Skip expensive resources**: Use `is_test` flag to skip creating resources that are slow or costly to clean up (e.g., KMS keys require a 7-day deletion window)
- **Test default values**: Validate that `optional()` defaults produce the expected resource configuration
- **Test environment differences**: Verify that `prod` and `non-prod` configurations differ as expected
- **Test tag values**: Verify both resource-level tags and provider-level `tags_all` values

## Security

### Sensitive data

- Mark variables containing secrets with `sensitive = true`
- Use sops for encrypted secrets at rest: `yamldecode(sops_decrypt_file(find_in_parent_folders("secrets.sops.enc.yml")))`
- Pass secrets through Terragrunt `inputs` rather than hardcoding them

### Security scanner suppressions

When suppressing security scanner findings, always document the rationale:

```hcl
# AWS Managed Keyでは出来なくてCustomer Managed Keyでは出来るKMSの細かい制御を
# 必要とする要件が無い為、Risk Acceptedとする
# trivy:ignore:AVD-AWS-0132
resource "aws_s3_bucket_server_side_encryption_configuration" "this" {
```

## Tools

- **CI**: Use the following tools for CI checks:
  - **Linter**: [tflint](https://github.com/terraform-linters/tflint) - Lint terraform files with the `all` preset and AWS plugin
  - **Formatter**: `terraform fmt` - Format terraform files
  - **Security scanner**: [trivy](https://github.com/aquasecurity/trivy) - Scan for security misconfigurations
  - **Unit tests**: `terraform test` - Native terraform testing framework
  - **Terragrunt validation**: `terragrunt hcl validate --inputs` - Validate Terragrunt configuration
- **Configuration**: tflint configuration is defined in `.tflint.hcl` at the repository root
  - Plugin preset: `all` (enables all rules)
  - AWS plugin with `deep_check = true`
- **local**: Use [pre-commit](https://github.com/pre-commit/pre-commit) to run these tools locally before committing changes
  - `terraform fmt`
  - `tflint`
- **Checks**: Do not merge PR with terraform that:
  - Fails `terraform fmt` check
  - Fails `tflint` check
  - Fails `terraform test`
  - Has `trivy` findings without documented Risk Accepted rationale
  - Has no unit tests for new resource definitions

## Best practices

1. **Testability**: Write testable terraform. Structure code so that resources can be validated with `command = plan` without creating real infrastructure
1. **Consistency**: Follow the established patterns in the codebase. Match the style of existing modules when creating new ones
1. **Explicit resource names**: Construct names in `locals` at the top of each file. Make the naming pattern visible
1. **Document every argument**: Include `(Required)` or `(Optional)` comments from the terraform Registry for every resource argument
1. **Registry references**: Add a `# refs:` URL comment as the first line inside every `resource` and `data` block
1. **Bilingual comments**: Every resource must have a brief English description. Business logic comments must have both English and Japanese
1. **Sensible defaults / living documentation**: Use `optional()` with defaults so modules work with minimal configuration. Variable files are living documents — provide populated defaults (including array items) and label each attribute as `(Optional)` for sensible defaults or `(Required)` for example-only defaults
1. **Environment safety**: Use `prod`/`non-prod` patterns for destructive settings (`force_destroy`, `deletion_protection`)
1. **Tag everything**: Apply `Name` and `NameShort` tags to every taggable resource. Ignore `CreatedAt`/`CreatedDate` in lifecycle
1. **DRY shared files**: Use Terragrunt symlinks for files that repeat across modules. Never manually create symlinked files
1. **Pin versions**: Pin terraform, terragrunt, and provider versions through environment variables and `root.hcl`
1. **Security by default**: Apply encryption, TLS enforcement, and public access blocking as defaults
1. **No hardcoding**: Use variables and Terragrunt locals for all configurable values. Never hardcode account IDs, regions, or resource names
1. **Avoid public modules**: Write custom modules rather than using public terraform modules for more control and security
1. **Lifecycle protection**: Use `prevent_destroy` for critical resources like KMS keys
1. **Keep modules focused**: Each infra module should group related resources (e.g., init = backend infrastructure). Avoid creating modules that are too broad
1. **Bash over HCL for data transformation**: Use bash scripts with `jq`/`yq`/`sed` for parsing files and transforming data — not HCL's `file()` + `split()` + `regex` chains. Use `run_cmd` + `jsondecode` for input, `after_hook` for output

## References

- [Terraform Language Documentation](https://developer.hashicorp.com/terraform/language)
- [Terraform Registry - AWS Provider](https://registry.terraform.io/providers/hashicorp/aws/latest/docs)
- [Terraform Registry - GitHub Provider](https://registry.terraform.io/providers/integrations/github/latest/docs)
- [Terragrunt Documentation](https://terragrunt.gruntwork.io/docs/)
- [Terraform Testing Documentation](https://developer.hashicorp.com/terraform/language/tests)
- [tflint Documentation](https://github.com/terraform-linters/tflint)
- [tflint Terraform Ruleset](https://github.com/terraform-linters/tflint-ruleset-terraform/blob/main/docs/rules/README.md)
- [Trivy Documentation](https://aquasecurity.github.io/trivy/)
