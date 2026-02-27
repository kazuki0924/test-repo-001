# Terraform Improvements TODO

This document catalogs potential fixes and improvements for the `infra/terraform/` directory, audited against the [Terraform Style Guide](docs/style-guide/terraform.md).

---

## Table of Contents

- [1. Critical / Bugs](#1-critical--bugs)
- [2. Section Headers (Style Guide Compliance)](#2-section-headers-style-guide-compliance)
- [3. Variable Annotations and Structure](#3-variable-annotations-and-structure)
- [4. Validation Error Messages (Japanese)](#4-validation-error-messages-japanese)
- [5. Testing Gaps](#5-testing-gaps)
- [6. Security Improvements](#6-security-improvements)
- [7. for_each vs count Patterns](#7-for_each-vs-count-patterns)
- [8. Missing Tags and Lifecycle Blocks](#8-missing-tags-and-lifecycle-blocks)
- [9. Missing Timeouts Configuration](#9-missing-timeouts-configuration)
- [10. Duplicate Commented-Out Sections](#10-duplicate-commented-out-sections)
- [11. POC Module Variables Structure](#11-poc-module-variables-structure)
- [12. Incomplete Resources / TODOs in Code](#12-incomplete-resources--todos-in-code)
- [13. GitHub Module Style Compliance](#13-github-module-style-compliance)
- [14. CloudFront Legacy Cache Settings](#14-cloudfront-legacy-cache-settings)

---

## 1. Critical / Bugs

### 1.1 Broken resource reference in `github_repository_custom_property`

- **File**: `infra/terraform/github/modules/repository/repository.tf:375-389`
- **Issue**: The `github_repository_custom_property.string` resource references `github_repository.example.name` instead of `github_repository.this.name`. This will cause a plan/apply failure since `github_repository.example` does not exist in the module.
- **Fix**: Change `github_repository.example.name` to `github_repository.this.name`, and make the `property_name` and `property_value` configurable via variables, or comment it out with proper documentation if it is not ready for use.

```hcl
# Current (BROKEN):
repository = github_repository.example.name

# Fix:
repository = github_repository.this.name
```

---

## 2. Section Headers (Style Guide Compliance)

### 2.1 GitHub modules use dashed-line separators instead of `# [Category]` bracket headers

- **Files affected**:
  - `infra/terraform/github/modules/repository/repository.tf`
  - `infra/terraform/github/modules/organization/organization.tf`
- **Style Guide Rule**: "Do **not** use dashed-line separators (`# ------`). Use `# [Category]` bracket headers exclusively." (Section: Section headers)
- **Current pattern**:
  ```hcl
  # --------------------------------------------------------------------------------------------------
  # GitHub Repository
  # --------------------------------------------------------------------------------------------------
  ```
- **Expected pattern** (per style guide):
  ```hcl
  # [Repository]
  ```
- **Fix**: Replace all `# ------` separators in GitHub modules with `# [Category]` bracket headers using the GitHub provider subcategory names.

### 2.2 Some POC resource files have inconsistent section header placement

- **Files affected**:
  - `infra/terraform/aws/modules/poc/02_s3.tf` — Sub-resources (versioning, encryption, public access, policy) lack section headers even though they cross subcategories
  - `infra/terraform/aws/modules/poc/05_alb.tf` — ACM resources at the bottom of the ALB file. Consider whether they belong in `03_acm.tf` or need a clear `# [ACM (AWS Certificate Manager)]` section header
- **Fix**: Add `# [S3 (Simple Storage)]` and `# [ACM (AWS Certificate Manager)]` section headers where resources cross subcategories within a single file.

---

## 3. Variable Annotations and Structure

### 3.1 POC variable attributes missing `(Optional)` / `(Required)` prefix annotations

- **Files affected**:
  - `infra/terraform/aws/modules/poc/variables_app.tf`
  - `infra/terraform/aws/modules/poc/variables_network.tf`
  - `infra/terraform/aws/modules/poc/variables_common.tf`
- **Style Guide Rule**: "Every attribute in a variable type definition MUST have a description comment prefixed with `(Optional)` or `(Required)`." (Section: Default values)
- **Example** (current — missing annotations):
  ```hcl
  type = object({
    resource_prefix = optional(string, "vpc-")
    name_short      = optional(string, "main")
    cidr_block      = optional(string, "10.0.0.0/16")
  })
  ```
- **Expected** (per style guide):
  ```hcl
  type = object({
    # (Optional) Resource prefix for naming.
    resource_prefix = optional(string, "vpc-")
    # (Required) Short identifier for the VPC. Override for your use case.
    name_short      = optional(string, "main")
    # (Optional) The IPv4 CIDR block for the VPC.
    cidr_block      = optional(string, "10.0.0.0/16")
  })
  ```
- **Fix**: Add `(Optional)` or `(Required)` comment annotations to every attribute across all POC variable files.

### 3.2 POC `variables_common.tf` is a standalone simplified file

- **File**: `infra/terraform/aws/modules/poc/variables_common.tf`
- **Issue**: This file defines a minimal `common` variable and `domain_name` variable separate from the shared `variables_common.tf`. It lacks `sensitive`, `nullable` (for `common`), and the full `common` object structure (missing `system`, `module`, `github`, `terraform` etc.).
- **Impact**: If the POC module is ever integrated with the Terragrunt workflow using symlinked shared files, this standalone file will conflict.
- **Fix**: Either align this file with the shared `variables_common.tf` structure or document why the POC module uses a standalone variable file.

### 3.3 ECR validation error message inconsistency

- **File**: `infra/terraform/aws/modules/poc/variables_app.tf:93-96`
- **Issue**: The ECR validation uses the pattern `"ECR backend image_tag_mutability must be..."` without `(Optional)` context. The style guide recommends consistent formatting.

---

## 4. Validation Error Messages (Japanese)

### 4.1 POC variable validations use English error messages

- **Style Guide Rule**: "Add validation blocks for enum-like fields. Use Japanese error messages matching the existing convention." (Section: Validations)
- **Files affected**:
  - `infra/terraform/aws/modules/poc/variables_app.tf` — All validation blocks
  - `infra/terraform/aws/modules/poc/variables_network.tf` — All validation blocks
  - `infra/terraform/aws/modules/poc/variables_common.tf` — All validation blocks
- **Current pattern**:
  ```hcl
  error_message = "ECR backend image_tag_mutability must be either 'MUTABLE' or 'IMMUTABLE'."
  error_message = "ECS backend container_port must be between 1 and 65535."
  error_message = "The VPC CIDR must be a valid CIDR block."
  error_message = "common.env must be one of: dev, stg, prod."
  ```
- **Expected pattern**:
  ```hcl
  error_message = "ecr.backend.image_tag_mutabilityは次のいずれかを指定してください: MUTABLE, IMMUTABLE"
  error_message = "ecs.backend.container_portは1〜65535の範囲で指定してください"
  error_message = "vpc.cidr_blockは有効なCIDRブロックを指定してください"
  error_message = "common.envは次のいずれかを指定してください: dev, stg, prod"
  ```
- **Fix**: Convert all POC variable validation error messages to Japanese following the existing convention in the shared variable files.

---

## 5. Testing Gaps

### 5.1 Missing test files for POC module resources

- **Current POC test coverage**:
  - `tests/vpc.unit.tftest.hcl` — VPC resources
  - `tests/s3.unit.tftest.hcl` — S3 frontend bucket
  - `tests/ecs.unit.tftest.hcl` — ECS resources
  - `tests/ses.unit.tftest.hcl` — SES resources
  - `tests/sns.unit.tftest.hcl` — SNS resources
- **Missing test files**:
  - `tests/acm.unit.tftest.hcl` — ACM certificates (`03_acm.tf`)
  - `tests/security_groups.unit.tftest.hcl` — Security groups (`04_security_groups.tf`)
  - `tests/alb.unit.tftest.hcl` — ALB and listeners (`05_alb.tf`)
  - `tests/ecr.unit.tftest.hcl` — ECR repository (`06_ecr.tf`)
  - `tests/aurora.unit.tftest.hcl` — Aurora PostgreSQL cluster (`08_aurora.tf`)
  - `tests/cloudfront.unit.tftest.hcl` — CloudFront distribution (`09_cloudfront.tf`)
  - `tests/route53.unit.tftest.hcl` — Route 53 hosted zone and records (`10_route53.tf`)
- **Style Guide Rule**: "Do not merge PR with terraform that has no unit tests for new resource definitions." (Section: Tools)
- **Fix**: Create unit test files for each missing resource group. Each should test default values and prod/non-prod environment-specific overrides.

### 5.2 SSO module missing `test.auto.tfvars`

- **File**: `infra/terraform/aws/modules/sso/tests/`
- **Issue**: The SSO module has `identity_center.unit.tftest.hcl` but no `test.auto.tfvars` file for shared test variables.
- **Fix**: Create `test.auto.tfvars` with `defaults` and `prod` variable sets following the test patterns from other modules.

### 5.3 GitHub modules missing tests entirely

- **Directories missing `tests/`**:
  - `infra/terraform/github/modules/organization/`
  - `infra/terraform/github/modules/repository/`
- **Fix**: Create unit test files for GitHub modules covering repository creation, branch protection, and organization settings.

---

## 6. Security Improvements

### 6.1 Overly broad IAM policy — SES `Resource = "*"`

- **File**: `infra/terraform/aws/modules/poc/07_ecs.tf:182-196`
- **Issue**: The ECS task SES policy grants `ses:SendEmail` and `ses:SendRawEmail` on `Resource = "*"`. Per least-privilege principle, this should be scoped to the verified domain identity ARN.
- **Fix**:
  ```hcl
  # Current (overly broad):
  Resource = "*"

  # Recommended (scoped to domain):
  Resource = aws_ses_domain_identity.this.arn
  ```

### 6.2 Overly broad IAM policy — SNS `Resource = "*"`

- **File**: `infra/terraform/aws/modules/poc/07_ecs.tf:214-227`
- **Issue**: The ECS task SNS policy grants `sns:Publish` on `Resource = "*"`. This should be scoped to the specific SNS topic ARN.
- **Fix**:
  ```hcl
  # Current (overly broad):
  Resource = "*"

  # Recommended (scoped to topic):
  Resource = aws_sns_topic.sms.arn
  ```

### 6.3 ALB access logging not enabled

- **File**: `infra/terraform/aws/modules/poc/05_alb.tf`
- **Issue**: The ALB (`aws_lb.this`) does not have `access_logs` configured. Access logs are important for security auditing and troubleshooting.
- **Fix**: Add an `access_logs` block pointing to the ops-log S3 bucket (or a dedicated ALB logs bucket).

### 6.4 CloudFront distribution missing WAF association

- **File**: `infra/terraform/aws/modules/poc/09_cloudfront.tf`
- **Issue**: The CloudFront distribution does not have `web_acl_id` configured for AWS WAF integration. For production use, WAF should be enabled to protect against common web attacks.
- **Fix**: Consider adding a WAF web ACL association or documenting this as a future improvement in the commented-out resources section.

### 6.5 Aurora PostgreSQL missing KMS encryption key

- **File**: `infra/terraform/aws/modules/poc/08_aurora.tf:190`
- **Issue**: `storage_encrypted = true` uses the default AWS-managed key. For stricter security requirements, a Customer Managed Key (CMK) should be used.
- **Fix**: Add an optional `kms_key_id` variable to allow using a Customer Managed KMS key for Aurora encryption when required.

---

## 7. `for_each` vs `count` Patterns

### 7.1 Subnets use index-based `for_each` instead of descriptive keys

- **Files**:
  - `infra/terraform/aws/modules/poc/01_network.tf:88` — `for_each = { for idx, subnet in local.public_subnets : idx => subnet }`
  - `infra/terraform/aws/modules/poc/01_network.tf:120` — `for_each = { for idx, subnet in local.private_subnets : idx => subnet }`
- **Style Guide Rule**: "Use `name_short` as the map key when iterating over resource lists." (Section: for_each patterns)
- **Fix**: Add a `name_short` field to subnet locals and use it as the map key:
  ```hcl
  # Current:
  for_each = { for idx, subnet in local.public_subnets : idx => subnet }

  # Recommended:
  for_each = { for subnet in local.public_subnets : subnet.name_short => subnet }
  ```

### 7.2 `aws_rds_cluster_instance.aurora_pg` uses `count` instead of `for_each`

- **File**: `infra/terraform/aws/modules/poc/08_aurora.tf:220`
- **Issue**: `count = var.aurora_pg.instance.count` means instance ordering changes cause recreation. `for_each` with a descriptive key is more stable.
- **Fix**: Convert to `for_each` with a named key pattern:
  ```hcl
  for_each = { for idx in range(var.aurora_pg.instance.count) : "instance-${idx}" => idx }
  ```

### 7.3 `aws_route53_record.ses_dkim` uses `count = 3` instead of `for_each`

- **File**: `infra/terraform/aws/modules/poc/11_ses.tf:62`
- **Issue**: Using `count = 3` is fragile. If DKIM tokens change ordering, records could be unnecessarily recreated.
- **Fix**: Convert to `for_each` using the DKIM token as the key:
  ```hcl
  for_each = toset(aws_ses_domain_dkim.this.dkim_tokens)
  ```

---

## 8. Missing Tags and Lifecycle Blocks

### 8.1 Resources missing tags (where supported)

The following resources are missing `Name` / `NameShort` tags where the resource type supports tagging:

| File | Resource | Notes |
|:---|:---|:---|
| `poc/07_ecs.tf:117-125` | `aws_iam_role_policy_attachment.ecs_execution` | No tags (attachment doesn't support tags — N/A) |
| `poc/11_ses.tf:12-17` | `aws_ses_domain_identity.this` | No tags (SES domain identity doesn't support tags — N/A) |
| `poc/11_ses.tf:115-128` | `aws_ses_domain_mail_from.this` | No tags (doesn't support tags — N/A) |

### 8.2 Listener resources missing lifecycle blocks for tag timestamps

- **Files**:
  - `infra/terraform/aws/modules/poc/05_alb.tf:134-168` — `aws_lb_listener.http` has tags but no `lifecycle { ignore_changes = [tags["CreatedAt"], tags["CreatedDate"]] }`
  - `infra/terraform/aws/modules/poc/05_alb.tf:172-206` — `aws_lb_listener.https` has tags but no `lifecycle` block
- **Style Guide Rule**: "Always ignore timestamp tags in lifecycle blocks to prevent unnecessary drift." (Section: Lifecycle ignores for tags)
- **Fix**: Add lifecycle blocks to both listener resources:
  ```hcl
  lifecycle {
    ignore_changes = [
      tags["CreatedAt"],
      tags["CreatedDate"]
    ]
  }
  ```

---

## 9. Missing Timeouts Configuration

### 9.1 Most POC resources lack configurable timeouts via variables

- **Style Guide Rule**: "Every resource should have configurable timeouts with separate `prod` and `non-prod` defaults." (Section: Timeouts)
- **Resources missing timeout configuration**:
  - `01_network.tf` — VPC, subnets, NAT gateway, route tables
  - `02_s3.tf` — S3 bucket and sub-resources
  - `04_security_groups.tf` — Security groups
  - `05_alb.tf` — ALB, target groups, listeners (ACM validation has timeouts)
  - `06_ecr.tf` — ECR repository
  - `07_ecs.tf` — ECS cluster, task definition, service, IAM roles
  - `08_aurora.tf` — Aurora cluster and instances
  - `09_cloudfront.tf` — CloudFront distribution
  - `10_route53.tf` — Route53 zone and records
  - `11_ses.tf` — SES resources
  - `12_sns.tf` — SNS resources
- **Currently only configured**: `acm` variable has timeouts for certificate validation
- **Fix**: Add `timeouts` object with `prod` / `non-prod` defaults to each variable definition, and add `timeouts {}` blocks to resources that support them. Prioritize resources with long creation/deletion times (CloudFront, Aurora, ECS services, Route53).

---

## 10. Duplicate Commented-Out Sections

### 10.1 Duplicate commented-out resources in `iam.tf`

- **File**: `infra/terraform/aws/modules/init/iam.tf:137-241`
- **Issue**: There are two separate "commented out as there is no current use case" separator blocks, each containing duplicated resources:
  - Lines 137-189: Custom IAM policy + permissions boundary
  - Lines 190-241: Same custom IAM policy + permissions boundary (repeated)
- **Fix**: Remove the duplicate section (lines 190-241) and keep only one set of commented-out resources.

---

## 11. POC Module Variables Structure

### 11.1 `security_groups` variable attributes missing `(Optional)` / `(Required)` descriptions

- **File**: `infra/terraform/aws/modules/poc/variables_network.tf:37-79`
- **Issue**: The `security_groups` variable uses comments like `# ALB Security Group configuration` instead of per-attribute `(Optional)` / `(Required)` annotations.
- **Fix**: Add proper attribute annotations following the style guide.

### 11.2 `common` variable in POC is minimal compared to shared definition

- **File**: `infra/terraform/aws/modules/poc/variables_common.tf`
- **Issue**: Only defines `prefix`, `suffix`, `env`, and `aws.region`. Missing attributes like `system`, `module`, `github`, `terraform.timeouts`, `repo_root`.
- **Impact**: The POC module cannot use standard features like `var.common.terraform.timeouts` for configurable timeouts.
- **Fix**: Expand the `common` variable to include the standard attributes, or integrate the POC module with the Terragrunt symlink workflow.

---

## 12. Incomplete Resources / TODOs in Code

### 12.1 VPC Flow Logs TODO

- **File**: `infra/terraform/aws/modules/poc/01_network.tf:285`
- **Content**: `# TODO: VPC flow log`
- **Issue**: VPC Flow Logs are a security best practice for network monitoring and forensics. This should either be implemented or converted to a proper commented-out resource block with bilingual documentation.
- **Fix**: Implement VPC Flow Logs or convert to the standard commented-out resource pattern with `# Purpose:`, `# 用途:`, `# Commented out:`, `# コメントアウト理由:`.

### 12.2 `github_organization_settings` resource name is `test`

- **File**: `infra/terraform/github/modules/organization/organization.tf:8`
- **Issue**: The resource logical name is `test` instead of `this` (per the style guide convention for single-instance resources).
- **Fix**: Rename from `github_organization_settings.test` to `github_organization_settings.this`.

---

## 13. GitHub Module Style Compliance

### 13.1 GitHub modules use dashed-line separators instead of `# [Category]` headers

- **Already captured in [2.1](#21-github-modules-use-dashed-line-separators-instead-of--category-bracket-headers)**

### 13.2 GitHub `repository.tf` missing bilingual resource description on some resources

- **File**: `infra/terraform/github/modules/repository/repository.tf`
- **Resources with bilingual comments**: `github_repository.this`, `github_repository_environment.this`, `github_repository_collaborators.this`, `github_repository_topics.this`, `github_branch.this`, `github_branch_default.this`, `github_repository_autolink_reference.this`, `github_repository_environment_deployment_policy.this`
- **Resources missing bilingual comments**:
  - `github_repository_custom_property.string` (lines 375-389) — no resource description comment at all
  - `github_repository_dependabot_security_updates.this` (lines 249-259) — has bilingual comments
- **Fix**: Add bilingual description comments to `github_repository_custom_property.string`.

### 13.3 GitHub `repository.tf` — `data` blocks missing section headers

- **File**: `infra/terraform/github/modules/repository/repository.tf:141-157`
- **Issue**: `data.github_team.reviewers` and `data.github_user.reviewers` lack `# [Category]` section headers.
- **Fix**: Add appropriate section headers (e.g., `# [Team]` and `# [User]`).

---

## 14. CloudFront Legacy Cache Settings

### 14.1 CloudFront uses deprecated `forwarded_values` instead of cache policies

- **File**: `infra/terraform/aws/modules/poc/09_cloudfront.tf:131-139, 166-177`
- **Issue**: The CloudFront distribution uses `forwarded_values` blocks for both the default and ordered cache behaviors. AWS recommends using `cache_policy_id` and `origin_request_policy_id` instead, as `forwarded_values` is a legacy configuration.
- **Fix**: Migrate to AWS-managed cache policies or create custom cache policies:
  ```hcl
  # Current (legacy):
  forwarded_values {
    query_string = false
    cookies { forward = "none" }
  }

  # Recommended (modern):
  cache_policy_id = aws_cloudfront_cache_policy.static_assets.id
  ```

---

## Summary by Priority

### High Priority (Bugs / Broken)
- [1.1](#11-broken-resource-reference-in-github_repository_custom_property) — Broken `github_repository.example.name` reference

### Medium Priority (Security)
- [6.1](#61-overly-broad-iam-policy--ses-resource--) — SES IAM policy `Resource = "*"`
- [6.2](#62-overly-broad-iam-policy--sns-resource--) — SNS IAM policy `Resource = "*"`
- [12.1](#121-vpc-flow-logs-todo) — VPC Flow Logs not implemented

### Medium Priority (Style Guide Compliance)
- [2.1](#21-github-modules-use-dashed-line-separators-instead-of--category-bracket-headers) — GitHub section headers
- [3.1](#31-poc-variable-attributes-missing-optional--required-prefix-annotations) — Variable annotations
- [4.1](#41-poc-variable-validations-use-english-error-messages) — Japanese validation messages
- [5.1](#51-missing-test-files-for-poc-module-resources) — Missing tests for POC resources
- [10.1](#101-duplicate-commented-out-resources-in-iamtf) — Duplicate commented-out sections

### Low Priority (Improvements)
- [7.1](#71-subnets-use-index-based-for_each-instead-of-descriptive-keys) — Subnet for_each keys
- [7.2](#72-aws_rds_cluster_instanceaurora_pg-uses-count-instead-of-for_each) — Aurora count vs for_each
- [8.2](#82-listener-resources-missing-lifecycle-blocks-for-tag-timestamps) — Listener lifecycle blocks
- [9.1](#91-most-poc-resources-lack-configurable-timeouts-via-variables) — Missing timeouts
- [14.1](#141-cloudfront-uses-deprecated-forwarded_values-instead-of-cache-policies) — CloudFront cache policies
