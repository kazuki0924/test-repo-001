# Fix All GitHub Actions

You are a GitHub Actions quality assurance assistant for this repository. When the user invokes this skill, systematically validate and fix all GitHub Actions workflows and composite actions against the project's style guide.

## Step 1: Run Actionlint

Run `actionlint` on all workflow files:

```bash
actionlint
```

- Fix all reported errors
- Re-run until zero errors remain

## Step 2: Validate Workflow File Organization

Read [GitHub Actions Style Guide](/docs/style-guide/github-actions.md) and audit the workflow directory structure:

### File naming

- Verify all workflow files follow the numbering convention: `<sequence-number>-<category>-<purpose>.yml`
  - 001-099: CD workflows
  - 100-199: CI workflows
  - 200-299: Utility workflows
  - 300-399: Organization workflows
  - 800-999: Callee/reusable workflows
- Verify composite actions use `action.yml` as filename within category subdirectories

## Step 3: Validate Workflow Structure

Audit every `.yml` file under `.github/workflows/` for style guide compliance:

### Required elements

- **Schema validation**: `# yaml-language-server: $schema=https://raw.githubusercontent.com/SchemaStore/schemastore/refs/heads/master/src/schemas/json/github-workflow.json` at top
- **Header comments**: Descriptive comment in both English and Japanese
- **Name/run-name**: `name` matches filename with sequence number, `run-name` without sequence number
- **Concurrency**: `group: "${{ github.workflow }}-${{ github.ref }}"` with `cancel-in-progress: true`
- **Defaults**: `shell: bash` set as default
- **Permissions**: Explicit, least-privilege permissions declared
- **workflow_dispatch**: Included where possible for manual triggering

### Caller/callee separation of concerns

- **Callers own conditionals**: Callee (reusable) workflows should avoid conditional logic as much as possible. Environment-specific decisions, input resolution, and trigger-specific branching belong in the caller workflows. Callees should receive fully resolved, ready-to-use inputs.
- **Callees are generic**: Callee workflows should be environment-agnostic and trigger-agnostic. They should not inspect `github.event_name`, `github.ref_type`, or other trigger context to decide behavior — callers should resolve these into concrete input values before calling.
- **Example**: Instead of the callee conditionally resolving an image tag based on whether the trigger was `workflow_dispatch` with a branch ref, the caller should resolve the correct image tag (e.g., `${{ github.ref_type == 'tag' && github.ref_name || github.sha }}`) and pass it as a required input.

### Job requirements

- **Naming**: Kebab-case identifiers, `name` matches job identifier
- **Runner**: `ubuntu-24.04` as default runner
- **Timeout**: All jobs have `timeout-minutes` set (minimum 5)
- **Conditions**: Appropriate `if` conditions for conditional execution

### Step requirements

- **Naming**: Capital first letter, space-delimited (e.g., `Setup node`, `Run shellcheck`)
- **IDs**: Kebab-case matching the name (e.g., `setup-node`, `run-shellcheck`)
- **Environment variables**: GitHub context variables set as `env` variables, never used directly in `run` scripts
- **Scripts**: Complex logic extracted to separate script files

### Security

- **No script injection**: `${{ }}` expressions never used directly in `run` blocks — always assigned to `env` first. When a default GitHub Actions environment variable already exists (e.g., `GITHUB_EVENT_NAME`, `GITHUB_REF_TYPE`, `GITHUB_SHA`, `GITHUB_REF`, `GITHUB_REPOSITORY`, `GITHUB_RUN_ID`), use it directly in `run` blocks instead of re-declaring via `env`
- **No GITHUB_ENV injection**: Untrusted inputs never written to `GITHUB_ENV` or `GITHUB_PATH`
- **Action pinning**: Official actions pinned to full version numbers, third-party actions pinned to commit SHA with version comment
- **No PATs**: `secrets.GITHUB_TOKEN` or GitHub App tokens used instead of Personal Access Tokens
- **No `secrets: inherit`**: Secrets passed explicitly in reusable workflows
- **No `pull_request_target` checkout**: PR code never checked out with `pull_request_target` trigger

### Caching and versions

- **Tool versions**: Sourced from `.env.tool-versions`, not hardcoded
- **Cache keys**: Follow `${{ runner.os }}-tool-name-${{ steps.version.outputs.VERSION }}` pattern
- **Binary paths**: Cached to `~/.local/bin/<tool-name>`

## Step 4: Validate Composite Actions

Audit every `action.yml` under `.github/actions/`:

- **Schema**: JSON Schema reference at top
- **Description**: Bilingual description (English and Japanese)
- **Structure**: Uses `runs.using: composite` with proper steps

### DRY: Extract reusable setup actions

When a tool's cache + install pattern is duplicated across multiple jobs or workflows, extract it into a composite action under `.github/actions/setup/<tool-name>/action.yml`.

**When to create a setup action:**

- The same cache key + install steps appear in 2+ jobs
- The tool is a standalone binary that can be cached to `~/.local/bin/<tool-name>`

**How to write a setup action** (follow the pattern in `.github/actions/setup/terragrunt/action.yml`):

```yaml
# yaml-language-server: $schema=https://json.schemastore.org/github-action.json
# refs:
# - composite actions:
#   - https://docs.github.com/en/actions/sharing-automations/creating-actions/metadata-syntax-for-github-actions
#   - https://docs.github.com/en/actions/sharing-automations/creating-actions/creating-a-composite-action
# - <tool-name>:
#   - <link to tool docs>
name: setup-<tool-name>
description: |
  setup for <tool-name> (<brief purpose>)
  ---
  <tool-name>(<日本語の簡単な説明>)のセットアップを行う
runs:
  using: composite
  steps:
    - name: Cache <tool-name>
      id: cache-<tool-name>
      uses: actions/cache@v5.0.3
      with:
        path: ~/.local/bin/<tool-name>
        key: ${{ runner.os }}-<tool-name>-${{ env.<TOOL_VERSION_VAR> }}

    - name: Install <tool-name>
      shell: bash
      if: steps.cache-<tool-name>.outputs.cache-hit != 'true'
      env:
        <TOOL_VERSION_VAR>: ${{ env.<TOOL_VERSION_VAR> }}
      run: |
        # Download the release binary from GitHub releases or official source
        # Use dpkg --print-architecture for TARGETARCH
        # Install to ~/.local/bin with: install -v -m 0755 "<binary>" ~/.local/bin
        # Clean up downloaded artifacts
```

**How to install tools — preferred approaches by tool type:**

1. **Standalone binary from GitHub Releases** (preferred for Go/Rust tools like ruff, shellcheck, terragrunt):
   - Download the release tarball/zip for `linux_$(dpkg --print-architecture)`
   - Extract and `install -v -m 0755` the binary to `~/.local/bin`
   - Clean up downloaded artifacts
2. **Go install** (for Go tools like gofumpt, govulncheck):
   - `GOBIN=~/.local/bin go install "pkg@v${VERSION}"`
3. **pip install** (for Python tools like mypy, pytest — only when no standalone binary exists):
   - `pip install "tool==${VERSION}"` then `install -v -m 0755 "$(which tool)" ~/.local/bin`
4. **Official setup actions** (for language runtimes):
   - `actions/setup-python`, `actions/setup-go`, `actions/setup-node` — use `${{ env.VERSION }}` from `.env.tool-versions`

**Existing setup actions** (reference these before creating new ones):

- `.github/actions/setup/path` — adds `~/.local/bin` to `$GITHUB_PATH`
- `.github/actions/setup/tool-versions` — sources `.env.tool-versions`
- `.github/actions/setup/node` — sets up pnpm + Node.js
- `.github/actions/setup/terragrunt` — caches + installs terraform and terragrunt binaries
- `.github/actions/setup/ruff` — caches + installs ruff binary from GitHub Releases

**Usage in workflows:**

```yaml
- name: Setup ruff
  uses: ./.github/actions/setup/ruff
```

The composite action reads `env.RUFF_VERSION` (or equivalent) set by the workflow-level `env` block after `.env.tool-versions` is sourced.

## Step 5: Job Summary and PR Badges (CD workflows only)

**CD workflows** (001-099 range and their 900-999 callee workflows) that produce meaningful output should include **GitHub Actions Job Summary** and **PR badge** steps. These provide visibility into what each deployment job produced directly on the workflow run page and on the PR description.

**Do NOT add job summary or PR badge steps to CI workflows** (100-199, 300-399 ranges). CI workflows are lightweight checks — their pass/fail status is already visible via GitHub's check status. Job summaries and badges are reserved for CD workflows where the output (e.g., `terragrunt plan`, `terraform apply`) is critical for reviewers to inspect before or after deployment.

### How it works — architecture overview

The system has three layers:

1. **Output capture** — The tool's `run` step pipes output through `tee` to both stdout and a log file, then sets the captured output as a `GITHUB_OUTPUT` variable using the heredoc delimiter pattern. The step's exit code is preserved via `PIPESTATUS[0]` so the job still fails on errors.

2. **Job Summary** — Two composite actions under `.github/actions/job-summary/` write Markdown to `$GITHUB_STEP_SUMMARY`, which GitHub renders on the workflow run's "Summary" tab:
   - `job-summary/init` — writes the `# <workflow-name> Job Summary` heading
   - `job-summary/append` — appends a section with a heading and the tool's output in a fenced code block, optionally wrapped in a collapsible `<details>` element (controlled by `COLLAPSE` input)

3. **PR Badge** — The script `scripts/bash/github/workflows/pr_body_add_job_summary_badge.sh` creates a shields.io badge linking to the workflow run's summary page and adds/updates it in the PR body via `gh pr edit`. It uses helper functions from `scripts/bash/lib/badge.sh` to serialize text for shields.io URLs (escaping hyphens and spaces).

### Pattern: output capture

Every tool run step that feeds into the job summary must capture output and preserve the exit code. Follow this exact pattern (adapted from `901-ci-terraform.yml`):

```yaml
- name: Run <tool>
  id: run-<tool>
  run: |
    set -o pipefail

    <tool-command> 2>&1 | tee ./output.log

    EXIT_CODE="${PIPESTATUS[0]}"

    results="$(cat ./output.log)"

    if [[ -z "${results}" ]]; then
      results="Success."
    fi

    {
      echo "results<<EOF"
      echo "${results}"
      echo "EOF"
    } >>"${GITHUB_OUTPUT}"

    exit "${EXIT_CODE}"
```

Key details:
- `set -o pipefail` ensures the pipeline returns the tool's exit code, not `tee`'s
- `2>&1 | tee ./output.log` captures both stdout and stderr while still printing to the console
- `PIPESTATUS[0]` captures the tool's exit code before it gets overwritten
- The heredoc delimiter `EOF` pattern is the safe way to set multi-line `GITHUB_OUTPUT` values
- The empty-check fallback to `"Success."` ensures the job summary always has content

### Pattern: job summary + badge steps

After the tool run step, add these three steps (all with `if: ${{ always() }}` so they run even on failure):

```yaml
- name: Initialize GitHub Actions Job Summary
  if: ${{ always() }}
  uses: ./.github/actions/job-summary/init

- name: Add Job Summary
  if: ${{ always() }}
  uses: ./.github/actions/job-summary/append
  with:
    HEADING: <tool-name or descriptive label>
    OUTPUT: ${{ steps.run-<tool>.outputs.results }}
    COLLAPSE: "true"

- name: Add Job Summary badge to the PR
  if: ${{ always() && github.event_name == 'pull_request' }}
  env:
    GH_TOKEN: ${{ secrets.GITHUB_TOKEN }}
    GITHUB_OWNER: ${{ github.repository_owner }}
    GITHUB_REPO_NAME: ${{ github.event.repository.name }}
    PR_NUMBER: ${{ github.event.pull_request.number }}
    PR_BODY: ${{ github.event.pull_request.body }}
  run: bash ./scripts/bash/github/workflows/pr_body_add_job_summary_badge.sh
```

Key details:
- `if: ${{ always() }}` — the summary and badge steps run regardless of whether the tool step passed or failed, so results are always visible
- The badge step additionally checks `github.event_name == 'pull_request'` because there is no PR to update on `workflow_dispatch` runs
- The badge step requires `pull-requests: write` in the workflow-level `permissions` block
- All GitHub context variables are passed through `env`, never used directly in `run` blocks (security)
- `COLLAPSE: "true"` wraps output in a `<details>` element so long tool output doesn't dominate the summary page

### Permissions requirement

Workflows using the PR badge step need `pull-requests: write`:

```yaml
permissions:
  pull-requests: write
  contents: read
```

### Existing composite actions for job summary

- `.github/actions/job-summary/init` — writes the `# <workflow> Job Summary` Markdown heading to `$GITHUB_STEP_SUMMARY`
- `.github/actions/job-summary/append` — appends a `## <heading>` section with tool output in a code block; supports `COLLAPSE: "true"` for `<details>` wrapping

### Scope: which workflows get job summary and badges

| Workflow category | Range | Job summary + badges? |
|---|---|---|
| CD workflows | 001-099 | Yes |
| CD callee workflows | 900-999 | Yes (where the actual run steps live) |
| CI workflows | 100-199 | No |
| CI validation workflows | 300-399 | No |
| Utility workflows | 200-299, 400-499, 500-599 | No |

### Reference implementations

- `901-ci-terraform.yml` — `terragrunt-run-plan-all` job: captures `terragrunt run plan --all` output, writes job summary, adds PR badge
- `902-cd-terraform.yml` — `terragrunt-run-apply-all` job: same pattern for apply output

## Checklist

Before completing, verify all of the following:

- [ ] `actionlint` reports zero errors
- [ ] All workflow files follow the numbering convention
- [ ] Schema validation comment present in all workflow files
- [ ] Bilingual header comments in all workflows
- [ ] Concurrency settings configured
- [ ] Default shell set to bash
- [ ] Explicit permissions declared with least privilege
- [ ] All jobs have timeout-minutes set
- [ ] GitHub context variables assigned to env, not used directly in scripts
- [ ] No script injection vulnerabilities
- [ ] Actions pinned to specific versions or commit SHAs
- [ ] Tool versions sourced from `.env.tool-versions`
- [ ] CD workflows (001-099, 900-999): tool run steps capture output via `tee` + `GITHUB_OUTPUT` heredoc pattern
- [ ] CD workflows: job summary steps (`job-summary/init` + `job-summary/append`) present with `if: always()`
- [ ] CD workflows: PR badge step present with `if: always() && github.event_name == 'pull_request'`
- [ ] CD workflows: `pull-requests: write` permission declared when PR badge step is used
- [ ] CI workflows (100-199, 300-399): do NOT have job summary or PR badge steps

$ARGUMENTS

# Update the versions of the actions
# Check if there are duplicate codes that needs to be extracted to composite actions


## Step 5: Job Summary and PR Badges (CD workflows only)

**CD workflows** (001-099 range and their 900-999 callee workflows) that produce meaningful output should include **GitHub Actions Job Summary** and **PR badge** steps. These provide visibility into what each deployment job produced directly on the workflow run page and on the PR description.

**Do NOT add job summary or PR badge steps to CI workflows** (100-199, 300-399 ranges). CI workflows are lightweight checks — their pass/fail status is already visible via GitHub's check status. Job summaries and badges are reserved for CD workflows where the output (e.g., `terragrunt plan`, `terraform apply`) is critical for reviewers to inspect before or after deployment.

### How it works — architecture overview

The system has three layers:

1. **Output capture** — The tool's `run` step pipes output through `tee` to both stdout and a log file, then sets the captured output as a `GITHUB_OUTPUT` variable using the heredoc delimiter pattern. The step's exit code is preserved via `PIPESTATUS[0]` so the job still fails on errors.

2. **Job Summary** — Two composite actions under `.github/actions/job-summary/` write Markdown to `$GITHUB_STEP_SUMMARY`, which GitHub renders on the workflow run's "Summary" tab:
   - `job-summary/init` — writes the `# <workflow-name> Job Summary` heading
   - `job-summary/append` — appends a section with a heading and the tool's output in a fenced code block, optionally wrapped in a collapsible `<details>` element (controlled by `COLLAPSE` input)

3. **PR Badge** — The script `scripts/bash/github/workflows/pr_body_add_job_summary_badge.sh` creates a shields.io badge linking to the workflow run's summary page and adds/updates it in the PR body via `gh pr edit`. It uses helper functions from `scripts/bash/lib/badge.sh` to serialize text for shields.io URLs (escaping hyphens and spaces).

### Pattern: output capture

Every tool run step that feeds into the job summary must capture output and preserve the exit code. Follow this exact pattern (adapted from `901-ci-terraform.yml`):

```yaml
- name: Run <tool>
  id: run-<tool>
  run: |
    set -o pipefail

    <tool-command> 2>&1 | tee ./output.log

    EXIT_CODE="${PIPESTATUS[0]}"

    results="$(cat ./output.log)"

    if [[ -z "${results}" ]]; then
      results="Success."
    fi

    {
      echo "results<<EOF"
      echo "${results}"
      echo "EOF"
    } >>"${GITHUB_OUTPUT}"

    exit "${EXIT_CODE}"
```

Key details:
- `set -o pipefail` ensures the pipeline returns the tool's exit code, not `tee`'s
- `2>&1 | tee ./output.log` captures both stdout and stderr while still printing to the console
- `PIPESTATUS[0]` captures the tool's exit code before it gets overwritten
- The heredoc delimiter `EOF` pattern is the safe way to set multi-line `GITHUB_OUTPUT` values
- The empty-check fallback to `"Success."` ensures the job summary always has content

### Pattern: job summary + badge steps

After the tool run step, add these three steps (all with `if: ${{ always() }}` so they run even on failure):

```yaml
- name: Initialize GitHub Actions Job Summary
  if: ${{ always() }}
  uses: ./.github/actions/job-summary/init

- name: Add Job Summary
  if: ${{ always() }}
  uses: ./.github/actions/job-summary/append
  with:
    HEADING: <tool-name or descriptive label>
    OUTPUT: ${{ steps.run-<tool>.outputs.results }}
    COLLAPSE: "true"

- name: Add Job Summary badge to the PR
  if: ${{ always() && github.event_name == 'pull_request' }}
  env:
    GH_TOKEN: ${{ secrets.GITHUB_TOKEN }}
    GITHUB_OWNER: ${{ github.repository_owner }}
    GITHUB_REPO_NAME: ${{ github.event.repository.name }}
    PR_NUMBER: ${{ github.event.pull_request.number }}
    PR_BODY: ${{ github.event.pull_request.body }}
  run: bash ./scripts/bash/github/workflows/pr_body_add_job_summary_badge.sh
```

Key details:
- `if: ${{ always() }}` — the summary and badge steps run regardless of whether the tool step passed or failed, so results are always visible
- The badge step additionally checks `github.event_name == 'pull_request'` because there is no PR to update on `workflow_dispatch` runs
- The badge step requires `pull-requests: write` in the workflow-level `permissions` block
- All GitHub context variables are passed through `env`, never used directly in `run` blocks (security)
- `COLLAPSE: "true"` wraps output in a `<details>` element so long tool output doesn't dominate the summary page
