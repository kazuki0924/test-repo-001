# GitHub Actions: Potential Improvements

> Items identified during a comprehensive review of all 43 workflows, 10 composite actions, and CI/CD configuration files.
> Bugs that were already fixed in `claude/review-github-actions-S8Jv3` are **not** listed here.

---

## Remaining Bugs

### 1. `workflow_dispatch` breaks caller workflows that use `github.base_ref`

**Affected workflows:**

- `002-cd-frontend-dev.yml`
- `003-cd-frontend-stg.yml`
- `005-cd-backend-go-dev.yml`
- `006-cd-backend-go-stg.yml`
- `101-cd-infra-terraform-aws-dev.yml`
- `102-cd-infra-terraform-aws-stg.yml`
- `104-cd-infra-terraform-github-dev.yml`
- `105-cd-infra-terraform-github-org.yml`

**Problem:** These workflows use `github.base_ref` for dynamic variable resolution:

```yaml
AWS_ACCOUNT_ID: "${{ vars[format('AWS_ACCOUNT_ID_{0}', github.base_ref)] }}"
ENVIRONMENT: ${{ github.base_ref }}
WORK_DIR: "infra/terraform/aws/environments/${{ github.base_ref }}"
```

`github.base_ref` is only populated for `pull_request` events. When triggered via `workflow_dispatch`, it is empty, causing:

- `ENVIRONMENT` to be an empty string
- `AWS_ACCOUNT_ID` to resolve to `vars['AWS_ACCOUNT_ID_']` (non-existent)
- `WORK_DIR` to end with a trailing slash and no environment suffix

**Suggested fix:** Add a `workflow_dispatch` input for the environment, and fall back to it:

```yaml
on:
  workflow_dispatch:
    inputs:
      environment:
        description: Target environment
        required: true
        default: dev
        type: choice
        options: [dev]

env:
  ENVIRONMENT: ${{ github.base_ref || inputs.environment }}
```

### 2. `103-cd-infra-terraform-aws-prod.yml` sets an unused `ENVIRONMENT` env var

**Problem:** Line 20 sets `ENVIRONMENT: ${{ github.base_ref }}` at the workflow level, but this workflow is triggered by tag push (not PR), so `github.base_ref` is always empty. The jobs hardcode `ENVIRONMENT: prod`, so this env var is never used — but it's misleading.

**Suggested fix:** Remove the workflow-level `env.ENVIRONMENT` or set it to `prod`.

### 3. Duplicate/conflicting Terragrunt provider cache paths

**Problem:** The `setup/terragrunt` composite action caches `~/.cache/terragrunt/providers`, while the callee workflows `803` and `804` set `TG_CACHE_DIR: ~/.terragrunt-provider-cache` and cache that path separately. These are different directories, which could mean providers are cached in a location that Terragrunt doesn't actually read from.

**Suggested fix:** Unify the cache path. Either remove the cache from the composite action and rely on the workflow-level `TG_CACHE_DIR`, or update both to use the same path.

### 4. Concurrency groups on both caller and callee workflows

**Problem:** Both caller and callee (reusable) workflows define their own `concurrency` groups with `cancel-in-progress: true`. The callee's concurrency group could independently cancel runs that the caller expects to complete.

**Suggested fix:** Remove `concurrency` from callee/reusable workflows (`801`, `802`, `803`, `804`) and let the caller workflows handle concurrency.

---

## Inconsistencies

### 5. Tool version sourcing: two approaches used interchangeably

Some workflows use the `setup/tool-versions` composite action, while others call `bash ./scripts/bash/github/actions/source_env_tool_versions.sh` directly:

| Approach | Workflows |
|---|---|
| `setup/tool-versions` action | 201, 404, 803, 804 |
| Direct bash script | 202, 203, 401, 402, 403, 405, 406, 407, 408 |

**Suggested fix:** Pick one approach and use it consistently. The composite action is cleaner.

### 6. Inconsistent pnpm setup

`201-ci-typescript.yml` uses both `setup/pnpm` and `setup/node` actions. But `404-ci-docs`, `405-ci-json`, `406-ci-yaml`, `407-ci-toml`, `408-ci-graphql` skip `setup/pnpm` and go directly to `setup/node`. The `setup/node` action sets up pnpm cache but assumes pnpm is already installed.

**Suggested fix:** Always call `setup/pnpm` before `setup/node` when pnpm is needed.

### 7. Missing `setup/path` in some workflows

`405-ci-json` and `408-ci-graphql` don't call `setup/path`, while all other workflows that install binaries to `~/.local/bin` do. Currently these workflows don't install binaries locally, but if they ever do, they'll break.

**Suggested fix:** Add `setup/path` to all workflows for consistency.

### 8. Inconsistent step ID usage

Callee workflows (`801`, `802`) use `id:` on every step. Most CI workflows don't use step IDs at all. Not a functional issue but inconsistent.

### 9. Unused `ENVIRONMENT` env var in caller workflows

Caller workflows `101`-`105` set `env: ENVIRONMENT: ${{ github.base_ref }}` at the workflow level, but the value is passed as an input to the callee — the workflow-level env var is never referenced.

**Suggested fix:** Remove the unused `env.ENVIRONMENT` from caller workflows.

---

## Improvement Suggestions

### 10. Split `402-ci-shell.yml` into parallel jobs

All checks (shellcheck, shfmt, bats, kcov) run sequentially in a single job. Splitting them into parallel jobs would reduce wall-clock time significantly since shellcheck, shfmt, and bats are independent of each other.

### 11. Split `406-ci-yaml.yml` into parallel jobs

ESLint, actionlint, and action-validator run sequentially in one job. These are independent and could be parallel jobs.

### 12. Consolidate binary install pattern into a composite action

Many workflows repeat the same pattern: check cache, download from GitHub releases, extract, install to `~/.local/bin`. A generic `setup/binary` composite action would reduce duplication across: hadolint, shellcheck, shfmt, golangci-lint, actionlint, action-validator, taplo, tflint, trivy, ecspresso, editorconfig-checker, ls-lint.

### 13. Add download checksum verification

Binary downloads use `wget` without SHA256 checksum verification. Adding checksum verification would protect against supply chain attacks where a release artifact is tampered with.

### 14. Pin GitHub Actions by commit SHA

Actions are pinned by tag (e.g., `actions/checkout@v6.0.2`) which is good, but pinning by commit SHA is more secure against tag mutation attacks.

### 15. Skip CI on draft PRs

CI workflows trigger on `ready_for_review` but don't skip drafts on the other event types (`opened`, `reopened`, `synchronize`). Adding `if: github.event.pull_request.draft == false` would save CI resources.

### 16. Add GitHub Environments for prod deployments

The TODOs in `004`, `007`, `103` mention this. Adding `environment: production` with required reviewers creates approval gates for production deployments.

---

## CI/CD Ideas

### High Value

| # | Idea | Description |
|---|---|---|
| 17 | Slack deployment notifications | The template `xxx-temp-slack-message-example.yml` exists but isn't active. Wire it into CD pipelines for deploy start/success/failure notifications. |
| 18 | Infracost for Terraform PRs | Add cost estimation comments on PRs that change infrastructure. Shows the dollar impact before merging. |
| 19 | Container image scanning | Add Trivy/Grype scanning for the Go backend Docker image in `802` before deploying to ECS. |
| 20 | E2E tests before deploy | Add Playwright/Cypress E2E tests in a staging environment before promoting to production. |
| 21 | CODEOWNERS enforcement | Add a `CODEOWNERS` file and require reviews from code owners for critical paths (infra, CI). |
| 22 | PR size warning | Add a workflow that comments on PRs exceeding a line count threshold (e.g., 500+ lines changed). |

### Medium Value

| # | Idea | Description |
|---|---|---|
| 23 | Lighthouse CI | Automated performance regression testing for the frontend SPA after build. |
| 24 | SAST scanning | Add CodeQL or Semgrep for static application security testing on Go/TypeScript. |
| 25 | Dependency license check | Scan dependencies for license compliance (`license-checker` for npm, `go-licenses` for Go). |
| 26 | Stale issue/PR bot | Automated cleanup of stale issues and PRs using `actions/stale`. |
| 27 | Deployment rollback | Automated rollback workflow triggered by health check failures post-deploy. |
| 28 | Database migration validation | If using DB migrations, add a CI check that validates migration files apply cleanly. |
| 29 | Go race detector | Add `-race` flag to Go tests in CI to catch data races early. |

### Nice to Have

| # | Idea | Description |
|---|---|---|
| 30 | DORA metrics dashboard | Track deployment frequency, lead time, change failure rate, MTTR using GitHub Actions data. |
| 31 | Dependency review action | Use `actions/dependency-review-action` to block PRs that introduce known vulnerabilities. |
| 32 | Build artifact retention | Save build artifacts with `actions/upload-artifact` for debugging failed deploys. |
| 33 | Scheduled security scans | Run Trivy/govulncheck on a cron schedule (e.g., daily) to catch newly disclosed CVEs even without code changes. |
| 34 | PR preview environments | Spin up ephemeral environments for frontend PR previews (S3 + CloudFront with a PR-specific prefix). |
| 35 | Workflow telemetry | Use `catchpoint/workflow-telemetry-action` to track CI performance and duration trends over time. |
| 36 | Node.js version matrix | Add Node.js version matrix to TypeScript CI to ensure compatibility across versions. |

---

## Automation Ideas

| # | Idea | Description |
|---|---|---|
| 37 | Auto-merge Dependabot PRs | Auto-approve and merge Dependabot PRs for minor/patch updates after CI passes. |
| 38 | Auto-close stale branches | Clean up feature branches that haven't been updated in 30+ days. |
| 39 | Auto-label by PR size | Automatically add `size/S`, `size/M`, `size/L`, `size/XL` labels based on changed lines. |
| 40 | Scheduled Terraform drift detection | Run `terragrunt plan` on a cron schedule to detect infrastructure drift. |
| 41 | Auto-set "Done" on merge | When a PR is merged, automatically update the linked GitHub Project item status to "Done" (currently only "In Progress" and "In Review" are automated). |
| 42 | Failed deployment issue creation | When a CD workflow fails, auto-create a GitHub issue with the failure details and relevant logs. |
