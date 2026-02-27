---
name: create-terraform-module
description: Style, standards, best practices, tips and tricks for creating terraform modules in this project
---

# Create terraform module skills

Follow the steps below to help the user create terraform modules that are consistent with the style, standards, best practices, tips and tricks outlined in this repository.

## Approach

### Step 1: Read the terraform Style Guide

Read through the terraform Style Guide located in `docs/style-guide/terraform.md` to familiarize yourself with the specific conventions and best practices that this team follows. Pay particular attention to:

- Module hierarchy (root module, infra module, resource module)
- Directory structure and file organization
- Naming conventions (resource naming pattern, resource prefixes, file naming)
- Resource definition patterns (locals, section headers, registry references, argument comments)
- Variable declaration patterns (optional() with defaults, prod/non-prod, validations)
- Tag requirements (Name, NameShort, lifecycle ignores)
- Environment-specific configuration (prod/non-prod lookup pattern, timeouts)
- Testing patterns (command = plan, test.auto.tfvars, -delete-me suffix)

### Step 2: Review existing modules

Review the existing terraform modules in `infra/terraform/aws/modules/` and `infra/terraform/github/modules/` to understand the common patterns and practices used by the team. The `init` module (`infra/terraform/aws/modules/init/`) is the primary reference implementation.

### Step 3: Fetch documentation from the terraform Registry

For every resource and data source the module will include, use `WebFetch` to retrieve the terraform Registry documentation page. Extract the full description of every argument (Required, Optional) and add these descriptions as comments above each argument in the resource block.

- AWS resources: `https://registry.terraform.io/providers/hashicorp/aws/latest/docs/resources/<resource_name_without_aws_prefix>`
- AWS data sources: `https://registry.terraform.io/providers/hashicorp/aws/latest/docs/data-sources/<data_source_name_without_aws_prefix>`
- GitHub resources: `https://registry.terraform.io/providers/integrations/github/latest/docs/resources/<resource_name_without_github_prefix>`
- GitHub data sources: `https://registry.terraform.io/providers/integrations/github/latest/docs/data-sources/<data_source_name_without_github_prefix>`

### Step 4: Determine the module type and file structure

Identify whether this is an AWS infra module, GitHub module, or reusable resource module, then create the appropriate directory structure:

- **AWS infra module**: `infra/terraform/aws/modules/<module_name>/` with numbered `XX_<resource_group>.tf` files
- **GitHub module**: `infra/terraform/github/modules/<module_name>/` with descriptive `<resource_group>.tf` files (no numbering)
- **Reusable resource module**: `infra/terraform/aws/modules/resource/<resource_type>/` with `main.tf`

Do NOT create symlinked files (`variables_common.tf`, `variables_aws.tf`, `provider.tf`, `data_common.tf`, `locals_common.tf`) - these are managed by Terragrunt.

### Step 5: Write resource files

Write each `.tf` file following the required structure:

1. `locals` block at the top for name construction
1. Section header comment with dashed-line separators
1. Resource blocks with:
   - `# refs:` comment with terraform Registry URL as the first line
   - `(Required)` or `(Optional)` description comment for every argument
   - `tags` block with `Name` and `NameShort`
   - `lifecycle` block ignoring `CreatedAt` and `CreatedDate` tags
   - `timeouts` block using `prod`/`non-prod` lookup
1. Use `for_each` with `name_short` as the map key for multi-instance resources
1. Use dynamic blocks for optional nested configurations
1. Explicitly set unused optional arguments to `null` or `false`
1. Add a brief English description comment for each resource (from provider documentation) before the resource block, followed by a more descriptive Japanese explanation that provides additional context (not a direct translation)
1. Use bilingual comments (English first, Japanese second) for business logic and domain-specific context. Japanese comments should provide additional context, not be direct translations

### Step 6: Write variables

Create variables in the appropriate shared directory (`infra/terraform/<provider>/shared/variables_<module_name>.tf`):

- Use `object()` types with `optional()` defaults at every level
- Include `resource_prefix`, `name_short`, and resource-specific attributes
- Add `force_destroy` and `deletion_protection` with `prod`/`non-prod` objects
- Add `timeouts` with `prod`/`non-prod` objects
- Add `validation` blocks with Japanese error messages
- Set `sensitive = false`, `nullable = false`, and provide a `default = {}`

### Step 7: Create terragrunt configuration (if needed)

If creating a new environment module, create `terragrunt.hcl` files in both the module directory (as a marker) and the environment directory (`infra/terraform/aws/environments/<env>/<module_name>/terragrunt.hcl`).

If the module uses resource sub-modules, create templatefiles at `infra/terraform/aws/shared/templatefile/<module_name>/main.tf.tftpl` and `outputs.tf.tftpl`.

### Step 8: Write unit tests

Create test files in `infra/terraform/<provider>/modules/<module_name>/tests/`:

1. One test file per resource group: `<resource>.unit.tftest.hcl`
1. A shared `test.auto.tfvars` with `defaults` and `prod` variable sets
1. Use `command = plan` for all unit tests (no real resource creation)
1. Test default values, environment-specific overrides (prod vs non-prod), tag values, and naming patterns
1. Use `-delete-me` suffix in test variables so leftover resources are identifiable
1. Use `is_test = true` to skip expensive resources in tests (e.g., KMS keys)

### Step 9: Validate

Run the following tools to validate the module:

1. `terraform fmt` - format all `.tf` files
1. `tflint` - lint terraform files
1. `trivy` - scan for security misconfigurations
1. `terraform test` - run unit tests
1. `terragrunt hcl validate --inputs` - validate Terragrunt configuration

## Checklist for authors

Before submitting for review, verify all of the following:

### Resource definitions

- [ ] Every `resource` and `data` block has a `# refs:` comment with the terraform Registry URL as the first line inside the block
- [ ] Every argument has a comment with `(Required)` or `(Optional)` and the description from the terraform Registry documentation
- [ ] Resource names follow `${var.common.prefix}${resource_prefix}${name_short}${var.common.suffix}` pattern
- [ ] Names are constructed in `locals` at the top of each file, not inline
- [ ] All taggable resources include `Name` and `NameShort` tags
- [ ] All taggable resources have `lifecycle.ignore_changes` for `tags["CreatedAt"]` and `tags["CreatedDate"]`
- [ ] Environment-specific settings (`force_destroy`, `deletion_protection`) use `prod`/`non-prod` lookup pattern
- [ ] `timeouts` block uses `prod`/`non-prod` lookup with `var.common.env == "prod" ? "prod" : "non-prod"`
- [ ] Dynamic blocks are used for optional or conditional nested configurations
- [ ] Unused optional arguments are explicitly set to `null` or `false`
- [ ] Each resource has a brief English description (from provider documentation) followed by a more descriptive Japanese explanation (not a direct translation)
- [ ] Business logic and domain-specific comments are bilingual (English first, Japanese second). Japanese provides additional context, not a direct translation

### File organization

- [ ] AWS infra module files use numbered prefixes (`01_`, `02_`, ...) ordered by dependency
- [ ] GitHub module files use descriptive names without numbering
- [ ] Section headers use `# ---...---` dashed-line separators
- [ ] Subsection headers use `# [Section Name]` bracket format
- [ ] File ordering within each `.tf` file follows: locals, section header, primary resource, sub-resources, data sources, policies
- [ ] All `output` blocks are in a dedicated `outputs.tf` file (never mixed with resources, modules, or locals)
- [ ] Template files use `outputs.tf.tftpl` for output blocks (separate from `main.tf.tftpl`)
- [ ] Symlinked files (`variables_common.tf`, `variables_aws.tf`, `provider.tf`, `data_common.tf`, `locals_common.tf`) are NOT manually created

### Variables

- [ ] Variables are defined in `infra/terraform/<provider>/shared/variables_<module_name>.tf`
- [ ] All variables use `object()` type with `optional()` defaults at every level
- [ ] Variables have `description`, `sensitive = false`, `nullable = false`, and `default = {}`
- [ ] `force_destroy` defaults to `true` for non-prod and `false` for prod
- [ ] `deletion_protection` defaults to `false` for non-prod and `true` for prod
- [ ] Validation blocks use Japanese error messages matching existing convention
- [ ] No `null` defaults unless justified (mutually exclusive, semantic not-configured, fallback, sensitive, irreversible) with a `# NOTE: null` comment
- [ ] Timeouts have sensible defaults with shorter values for non-prod and longer for prod

### Testing

- [ ] Unit test files exist for each resource group: `<resource>.unit.tftest.hcl`
- [ ] `test.auto.tfvars` provides shared test variables with `defaults` and `prod` sets
- [ ] All tests use `command = plan` (no real resource creation)
- [ ] Tests validate default values for non-prod environment
- [ ] Tests validate prod-specific overrides (e.g., `deletion_protection`, `force_destroy`)
- [ ] Tests validate tag values (`Name`, `NameShort`)
- [ ] Tests validate resource naming pattern
- [ ] Tests use `suffix = "-delete-me"` for easy cleanup identification
- [ ] Tests use `is_test = true` to skip expensive resources

### CI and tooling

- [ ] `terraform fmt` reports no formatting issues
- [ ] `tflint` reports zero errors
- [ ] `trivy` reports no findings (or findings have documented Risk Accepted rationale with `trivy:ignore` comments in Japanese)
- [ ] `terraform test` passes all unit tests
- [ ] `terragrunt hcl validate --inputs` passes (if applicable)

### Security

- [ ] Encryption is enabled by default where applicable
- [ ] TLS enforcement is configured where applicable
- [ ] Public access is blocked by default where applicable
- [ ] Sensitive variables are marked with `sensitive = true`
- [ ] No hardcoded account IDs, regions, secrets, or resource names

## Checklist for reviewers

When reviewing a terraform module PR, verify the following:

### Correctness

- [ ] Resource arguments match the terraform Registry documentation for the provider version in use
- [ ] `for_each` keys use `name_short` for readable `terraform test` output and stable resource addresses
- [ ] `depends_on` is only used when terraform cannot infer the dependency from resource references
- [ ] Conditional logic (`count`, `for_each` filters, dynamic blocks) handles edge cases correctly
- [ ] Variable defaults produce a valid, working minimal configuration when `default = {}` is used

### Style guide compliance

- [ ] Module follows the patterns established in `docs/style-guide/terraform.md`
- [ ] Code matches the style of existing modules (especially the `init` module as reference)
- [ ] No unnecessary deviation from established conventions

### Naming and organization

- [ ] Resource names follow the `${prefix}${resource_prefix}${name_short}${suffix}` pattern
- [ ] File numbering reflects actual dependency order (foundational resources first)
- [ ] Resource prefix abbreviations are consistent with existing modules (e.g., `s3-`, `ddb-`, `kms-`, `iam-role-`)
- [ ] Terraform identifiers use `this` for single-instance resources or descriptive names for specific ones

### Environment safety

- [ ] Destructive settings (`force_destroy`, `deletion_protection`) have correct `prod`/`non-prod` defaults
- [ ] Production defaults are protective (e.g., `force_destroy = false`, `deletion_protection = true`)
- [ ] Non-production defaults favor development convenience (e.g., `force_destroy = true`)
- [ ] Timeouts are reasonable for both prod (longer) and non-prod (shorter) environments
- [ ] `lifecycle.prevent_destroy` is used for critical resources (e.g., KMS keys)

### Test quality

- [ ] Tests cover the default (non-prod) configuration
- [ ] Tests cover the prod-specific configuration overrides
- [ ] Tests verify tag values, naming patterns, and environment-specific behavior
- [ ] Tests are self-contained and work with `command = plan` only
- [ ] Test variable sets (`defaults`, `prod`) are complete and realistic
- [ ] Expensive resources are skipped via `is_test` flag

### Security review

- [ ] No public access enabled by default
- [ ] Encryption at rest is configured where the resource supports it
- [ ] TLS/SSL enforcement is in place for data in transit
- [ ] IAM policies follow least privilege principle
- [ ] Any `trivy:ignore` suppressions have documented rationale in Japanese
- [ ] No secrets, credentials, or account IDs are hardcoded

### Documentation

- [ ] Every resource has a `# refs:` link to the terraform Registry
- [ ] Every argument has a `(Required)`/`(Optional)` comment from the Registry
- [ ] Each resource has a brief English description (from provider documentation) followed by a descriptive Japanese explanation (not a direct translation)
- [ ] Business logic and security decisions have bilingual comments (English first, Japanese second). Japanese provides additional context, not a direct translation
- [ ] External AWS/GitHub documentation is referenced where relevant
