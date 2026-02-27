# GitHub Actions Style Guide

This guide outlines the style, standards, best practices, tips and tricks for writing GitHub Actions in this project.

- [GitHub Actions Style Guide](#github-actions-style-guide)
  - [File organization](#file-organization)
    - [Naming conventions](#naming-conventions)
    - [Directory structure](#directory-structure)
  - [Workflow structure](#workflow-structure)
    - [Blank lines](#blank-lines)
    - [Schema validation](#schema-validation)
    - [Header comments](#header-comments)
    - [Basic configuration](#basic-configuration)
    - [Trigger configuration](#trigger-configuration)
    - [Concurrency Settings](#concurrency-settings)
    - [Default settings](#default-settings)
    - [Permissions](#permissions)
  - [Jobs](#jobs)
    - [Naming Conventions](#naming-conventions-1)
    - [Runner Environment](#runner-environment)
    - [Conditional Execution](#conditional-execution)
    - [Timeout Settings](#timeout-settings)
  - [Steps](#steps)
    - [Naming Conventions](#naming-conventions-2)
    - [Example Sequence](#example-sequence)
    - [Environment Variables](#environment-variables)
  - [Caller/Callee workflows](#callercallee-workflows)
  - [Composite Actions](#composite-actions)
  - [Scripts](#scripts)
  - [Caching](#caching)
  - [Versions](#versions)
  - [action](#action)
  - [GitHub API](#github-api)
  - [Idempotency](#idempotency)
  - [Cost efficiency](#cost-efficiency)
  - [Tools](#tools)
  - [Best practices](#best-practices)
  - [Security best practices](#security-best-practices)
  - [Job Summary and PR Badges](#job-summary-and-pr-badges)
    - [Scope](#scope)
    - [Output capture pattern](#output-capture-pattern)
    - [Job Summary and PR Badge steps pattern](#job-summary-and-pr-badge-steps-pattern)
  - [References](#references)

## File organization

### Naming conventions

- **Workflow Files**: Use a consistent prefixed numbering system for ordering workflows logically in both the GitHub UI and in file systems:
  - `<sequence-number>-<category>-<(optional)sub-category>-<purpose>.yml`
  - Examples:
    - `001-cd-release-please.yml`
    - `101-ci-docs.yml`
    - `201-utils-issues-labeler.yml`

- **Sequence Numbering**:
  - 001-099: Application CD workflows
  - 101-199: Infrastructure CD workflows
  - 200-299: Application CI workflows
  - 300-399: Infrastructure CI workflows
  - 400-499: General CI workflows
  - 500-599: Project management workflows (organization maintenance)
  - 600-699: Organization workflows (organization maintenance)
  - 800-899: Reserved for callee workflows (e.g., reusable workflows)

### Directory structure

- **Workflows Directory**: `.github/workflows/` - Contains all workflow definition files
- **Actions Directory**: `.github/actions/` - Contains reusable composite actions organized by category
  - Composite action's fFile name should be `action.yml`(e.g. `.github/actions/setup/node/action.yml`)

## Workflow structure

### Blank lines

Top-level keys in YAML files must be separated by exactly one blank line.

```yaml
# Bad
name: 001-cd-release-please
run-name: cd-release-please

# Good
name: 001-cd-release-please

run-name: cd-release-please

```

### Schema validation

Always include the JSON Schema reference at the top of workflow files for latest editor validation:

```yaml
# yaml-language-server: $schema=https://raw.githubusercontent.com/SchemaStore/schemastore/refs/heads/master/src/schemas/json/github-workflow.json
```

There should always be exaclty one blank line following the JSON Schema reference.

### Header comments

Include a brief summary at the top of the workflow file describing its purpose and any important notes. Add descriptions in both English and Japanese. Add comments for any non-obvious configurations or logic here if needed.

```yaml
# Brief description of what the workflow does
# ---
# ワークフローの簡単な説明
```

There should always be exaclty one blank line following the header comments.

### Basic configuration

Set consistent workflow metadata:

```yaml
name: 201-utils-issues-labeler

run-name: utils-issues-labeler
```

- `name`: Use the same format as the filename with sequence number
- `run-name`: Use the same name without the sequence number

### Trigger configuration

Configure appropriate triggers based on workflow purpose:

- **Example CI workflows** (for changes made to PRs):

```yaml
on:
  pull_request:
    branches:
      - dev
      - stg
      - prod
    paths:
      - "**.sh"
      - "**.bats"
    types:
      - opened
      - reopened
      - synchronize
      - ready_for_review

  workflow_dispatch: {}
```

- **Example CD workflows** (for merged PR):

```yaml
on:
  pull_request:
    branches:
      - dev
      - stg
      - prod
    types:
      - closed

  workflow_dispatch: {}
```

- **Example utility workflows** (for issues):

```yaml
on:
  issues:
    types:
      - opened
      - reopened
```

- Always include `workflow_dispatch: {}` for manual triggering

### Concurrency Settings

Prevent duplicate workflow runs with consistent concurrency settings:

```yaml
concurrency:
  group: "${{ github.workflow }}-${{ github.ref }}"
  cancel-in-progress: true
```

### Default settings

Set default shell to bash for all `run` commands:

```yaml
defaults:
  run:
    shell: bash
```

### Permissions

Follow the principle of least privilege with explicit permissions:

```yaml
permissions:
  id-token: write
  pull-requests: write
  issues: write
  contents: read
```

## Jobs

### Naming Conventions

- **Job identifier (key)**: Choose descriptive names that show the job's purpose. Use kebab-case (e.g. `build-app`, `run-tests`, `deploy-staging`)
- **Job name**: Should be same as Job identifier

```yaml
jobs:
  build-app:          # Job identifier (key)
    name: build-app   # Display name (should match the identifier)
```

### Runner Environment

Use Ubuntu runner with the latest fixed version as the default runner:

```yaml
jobs:
  shellcheck:
    name: shellcheck
    runs-on: ubuntu-24.04
```

### Conditional Execution

- Add conditions for job execution when it's appropriate:
- Wrap the condition with `${{}}` if there's more than one condition

```yaml
jobs:
  shellcheck:
    name: shellcheck
    runs-on: ubuntu-24.04
    if: github.event.pull_request.draft == false
```

> [!NOTE]
> Consider turning the workflow to become callee workflows with `workflow_call`, which you can avoid duplicating the same `if` condition within jobs by using the single `if` condition in the caller workflow

### Timeout Settings

All jobs should have at least a timeout set to 5 minutes to prevent hanging for the default 6 hours:

```yaml
jobs:
  job-name:
    timeout-minutes: 5
```

## Steps

### Naming Conventions

- **name**: Use descriptive names starting with capital letters delimited by spaces for steps:
  - `Checkout`
  - `Setup node`
  - `Run shellcheck`
- **id**: Use kebab-case matching the `name`:
  - `checkout`
  - `setup-node`
  - `run-shellcheck`

### Example Sequence

1. Checkout the repository(if needed):

```yaml
- name: Checkout
  uses: actions/checkout@v6.0.2
```

Use the following options to speed up the checkout process if you don't need the full history:

```yaml
  with:
    fetch-depth: 0
```

1. Source tool versions environment variables(if needed):

```yaml
- name: source .env.tool-versions
  run: |
    bash ./scripts/bash/github/actions/source_env_tool_versions.sh
```

> [!NOTE]
> This composite action sources the `.env.tool-versions` file and sets the environment variables for the tools used in the workflow

1. Example: Extracting tool versions for caching(if needed):

```yaml
- name: Extract shellcheck version
  id: shellcheck-version
  run: |
    VERSION="${SHELLCHECK_VERSION:-0.9.0}"
    echo "VERSION=${VERSION}" >> ${GITHUB_OUTPUT}
```

This step provides the version value to use in the cache key

1. Example: Setup caching for a tool(if needed):

```yaml
- name: Cache shellcheck
  id: cache-shellcheck
  uses: actions/cache@v5.0.3
  with:
    path: ~/.local/bin/shellcheck
    key: ${{ runner.os }}-shellcheck-${{ steps.shellcheck-version.outputs.VERSION }}
```

- **key**: Use a key for each cache entry with the following format to ensure uniqueness with OS and version:
- **Path for binaries**: Use `~/.local/bin/<tool-name>` for the path where you install and cache the tool binary
  - This is to avoid unnecessary permissions issues

```yaml
${{ runner.os }}-tool-name-${{ steps.tool-version.outputs.VERSION }}
```

1. Example: Install tools if not cached(if needed):

```yaml
- name: Install shellcheck
  if: steps.cache-shellcheck.outputs.cache-hit != 'true'
  env:
    SHELLCHECK_VERSION: ${{ steps.shellcheck-version.outputs.VERSION }}
  run: |
    mkdir -p ~/.local/bin
    BINARY_NAME="shellcheck"
    REPOSITORY_NAME="koalaman/shellcheck"
    VERSION="${SHELLCHECK_VERSION}"
    TAG_NAME="v${VERSION}"
    TARGETARCH="$(arch)"
    RELEASE_FILE_NAME_WO_EXTENSION="${BINARY_NAME}-${TAG_NAME}.linux.${TARGETARCH}"
    RELEASE_FILE_NAME="${RELEASE_FILE_NAME_WO_EXTENSION}.tar.xz"
    wget --progress=dot:giga "https://github.com/${REPOSITORY_NAME}/releases/download/${TAG_NAME}/${RELEASE_FILE_NAME}"
    tar -Jxf "${RELEASE_FILE_NAME}"
    mv -v "shellcheck-v${VERSION}/shellcheck" "${BINARY_NAME}"
    install -v -m 0755 "${BINARY_NAME}" ~/.local/bin
    rm -rf "${RELEASE_FILE_NAME}" "${BINARY_NAME}" "shellcheck-v${VERSION}"
```

> [!NOTE]
> The logic required to install the tool varies from tool to tool, so you will need to adjust the install logic accordingly

1. Example: Add tools to PATH:

```yaml
- name: Add tools to PATH
  run: echo "${HOME}/.local/bin" >> "${GITHUB_PATH}"
```

1. Run the main workflow logic:

```yaml
- name: Run shellcheck
  run: |
    # Main logic
```

### Environment Variables

Never use GitHub context variables directly in scripts. Set them as environment variables first:

```yaml
- name: Process branch
  env:
    BRANCH_NAME: ${{ github.event.ref }}
  run: |
    echo "Processing branch: ${BRANCH_NAME}"
```

## Caller/Callee workflows

Create reusable workflows when you need to use the same jobs across environments.

- **Callers own conditionals**: Callee (reusable) workflows should avoid conditional logic as much as possible. Environment-specific decisions, input resolution, and trigger-specific branching belong in the caller workflows. Callees should receive fully resolved, ready-to-use inputs.
- **Callees are generic**: Callee workflows should be environment-agnostic and trigger-agnostic. They should not inspect `github.event_name`, `github.ref_type`, or other trigger context to decide behavior — callers should resolve these into concrete input values before calling.

## Composite Actions

Create reusable composite actions for common tasks to avoid duplication.

- **JSON Schema**: Use the JSON Schema reference at the top of the workflow file for latest editor validation
- **Description**: Use the `description` field to describe the composite action
  - Add descriptions in both English and Japanese

```yaml
# e.g. .github/actions/setup/node/action.yml
# yaml-language-server: $schema=https://json.schemastore.org/github-action.json
name: setup-node
description: |
  setup for node
  ---
  nodeのセットアップを行う
runs:
  using: composite
  steps:
    - uses: actions/setup-node@v4.3.0
      with:
        node-version: "${{ env.NODE_VERSION }}"
        cache: npm
```

Example: Using these composite actions in workflows:

```yaml
- name: Setup Node.js
  uses: ./.github/actions/setup/node
```

## Scripts

Extract complex logic to separate scripts(bash, python, etc.) to allow better editor support and CI integrations:

```yaml
- name: Run setup script
  run: |
    bash ./scripts/bash/github/actions/some_scripts.sh
```

## Caching

- Always try to cache dependencies to speed up workflow runs
- When using package managers(e.g. npm, pip) to install dependencies, use the official actions' built-in caching mechanisms if they exist
- **Key**: If you're using `actions/cache`, use the following key patterns:
  - `${{ runner.os }}-tool-name-${{ steps.some-tool-version.outputs.VERSION }}`
  - `${{ runner.os }}-tool-name-${{ hashFiles('**/some-lockfile') }}`

## Versions

- Keep tool versions in `.env.tool-versions` and import them in the workflow to enforce consistency across environments
- For actions, refer to [action](#action)

## action

- **Prefer official actions**: e.g. `actions/*` `github/*`, `aws-actions/*`, etc.
  - **Pin versions**: Always pin versions of the above actions to using the full version numbers (e.g., `v4.1.1` instead of `v4`)
- When using third-party actions that doesn't qualify for the above, consider the following:
  - **Use verified marketplace actions**: Use verified marketplace actions when possible
  - **Use hash pinning**: Pin actions to their commit SHA for better security.
    - Example: `uses: some/action@692973e3d937129bcbf40652eb9f2f61becf3332 # v4.1.7`
    - Include the version in a comment for readability and easier updates
  - **Avoid "unpinnable" actions**: Be cautious with actions that have external or dynamic dependencies
    - Avoid actions that download code from external sources without verification
    - Review the source code of actions you use to identify security risks

## GitHub API

- **Use gh**: If you need to use GitHub API, always use `gh`
  - Never use `curl` or `wget` to send requests to the GitHub API
  - Never use `actions/github-script` to send requests to the GitHub API unless it's applicable
  - Use `python` to make requests to the GitHub API when you want to use external python libraries to achieve the goal

## Idempotency

- Ensure the workflow works the same way every time it runs
- Avoid side effects that depend on the state of the repository or environment

## Cost efficiency

Be mindful of GitHub Actions usage limits and costs as each job counts as a billable minute.

- Use `if` conditions to skip unnecessary jobs or steps
- Combine jobs into a single job if you can estimate that those jobs will finish in less than a minute combined

## Tools

- **CI**: Use the following tools for CI checks:
  - **Linter/formatter**: [eslint-plugin-yml](https://github.com/ota-meshi/eslint-plugin-yml) - ESLint plugin for YAML
  - **Linter**: [actionlint](https://github.com/rhysd/actionlint) - A linter for GitHub Actions workflows
  - **Security scan**: [zizmor](https://github.com/zizmorcore/zizmor) - A security scanner for GitHub Actions workflows
- **Observability**: Use the following tools for observability:
  - **GitHub Organization monitoring**: [allstar](https://github.com/ossf/allstar) - A GitHub Action for monitoring organization-wide security vulnerabilities
- **local**:
- Use [pre-commit](https://github.com/pre-commit/pre-commit) to run these tools locally before committing changes
  - `actionlint`
  - `eslint-plugin-yml`
- Use [act](https://github.com/nektos/act) to run GitHub Actions locally for testing and debugging complex github actions specific logics
- **Checks**: Do not merge PR with GitHub workflows/actions that:
  - Fails any of the above checks
  - Has no documentation

## Best practices

- **Keep it DRY**: Create reusable workflows or composite actions for common tasks to avoid duplication
- **Write self-documenting code**: Structure yaml files consistently and add comments for key sections
- **Include meaningful comments**: Document why a workflow exists and any non-obvious configurations
- **Document requirements**: Specify needed secrets, variables, and configurations in workflow comments
- **Keep workflows focused**: Each workflow should have a clear, single responsibility
- **Favor consistency over cleverness**: Prefer readable, maintainable patterns over complex optimizations
- **Handle errors effectively**: Include error handling in all logics
- **Standardize naming conventions**: Maintain consistent naming across jobs, steps, and outputs for better readability
- **Prefer declarative over imperative**: Use built-in actions when available instead of custom scripts
- **Optimize for workflow speed**: Structure workflows to reduce execution time
- **Reduce artifact sizes**: Upload essential files as artifacts to reduce storage usage
- **Check inputs and outputs**: Apply input validation to prevent bad data from causing failures
- **Apply backoff for rate limits**: Add exponential backoff for API calls to prevent rate limit errors
- **Add retry logic**: Create retry mechanisms for unreliable operations like network requests
- **Plan for failures**: Create workflows that handle common failure modes with clear error messages
- **Track execution times**: Identify and resolve performance bottlenecks through duration metrics
- **Export telemetry data**: Add steps that export logs, metrics, and other observability information
- **Add status badges**: Include workflow status badges in README files for visibility

## Security best practices

- **Prevent script injection attacks**: Guard against script injection from untrusted inputs
  - Never use inputs directly in commands without sanitization
  - Use environment variables to pass untrusted inputs to scripts

   Example of unsafe script usage:

   ```yaml
   # Don't do this:
   - name: Unsafe script
     run: |
       title="${{ github.event.pull_request.title }}"
       if [[ ${title} =~ ^octocat ]]; then
         echo "PR title starts with 'octocat'"
       fi

   # Do this instead:
   - name: Safe script
     env:
       TITLE: ${{ github.event.pull_request.title }}
     run: |
       if [[ ${TITLE} =~ ^octocat ]]; then
         echo "PR title starts with 'octocat'"
       fi
   ```

- **Watch for GitHub Environment File injection**: Avoid writing to `GITHUB_ENV` and `GITHUB_PATH` from untrusted inputs
  - These files affect later steps, potentially granting access to secrets
  - Never write untrusted content to these special files

- **Use OpenID Connect (OIDC) for authentication**: Avoid long-lived credentials for cloud providers

- **Enable Dependabot for Actions**: Keep actions updated with security patches

- **Use CODEOWNERS for workflow files**: Apply CODEOWNERS to control changes to workflow files
  - Add the `.github/workflows` directory to CODEOWNERS to require review
  - e.g.

   ```yaml
   # Require approval for GitHub Actions workflow changes
   /.github/workflows/ @org/security-team
   ```

- **Apply branch protection for workflow files**: Protect critical workflow files from unauthorized changes
  - Add branch protection rules for paths containing workflow files
  - Enable "Dismiss stale pull request approvals when commits reach the branch" option
  - Consider implementing commit signing requirements for workflow changes

- **GitHub token management**: Never use Personal Access Tokens (PATs) for GitHub API calls in workflows
  - Use the `secrets.GITHUB_TOKEN` when possible as it scopes to the current repository
  - When you need stronger permissions, always prefer GitHub App installation tokens over Personal Access Tokens as they are short-lived and scoped to the installation

- **Secure secrets management**: Handle secrets with proper security practices
  - Never use structured data as a secret (JSON, YAML)
  - Register values generated from secrets as new secrets if they appear in logs
  - Audit how secrets get used in your workflows
  - Rotate secrets often to reduce exposure impact
  - Consider using required reviewers for environment secrets
  - Never use patterns that expose all secrets to workflow steps but pass required secrets directly:

   ```yaml
   # Don't do this:
   env:
     SECRETS: ${{ toJson(secrets) }}

   # Do this instead:
   env:
     MY_SECRET: ${{ secrets.MY_SECRET }}
   ```

  - Avoid using `secrets: inherit` in reusable workflows
  - Create environment-level secrets with required approvers for sensitive deployments
    - Remember that any user with write access to a repository can access its secrets

- **Apply "Living Off The Pipeline" protection**: Guard against abuse of legitimate CI/CD tools
  - Be wary of linters, test runners, and scanners that can execute arbitrary code
  - Audit tools used in workflows for potential security risks or execution capabilities
  - Isolate risky tools in separate jobs with limited permissions and no access to secrets

- **Guard against "PWN Request" attacks**: Never checkout untrusted code with privileged triggers
  - The `pull_request_target` and `workflow_run` triggers run with repository context and secrets
  - Avoid checking out PR code in these workflows:

   ```yaml
   # Don't do this with pull_request_target:
   on: pull_request_target
   steps:
     - uses: actions/checkout@v4
       with:
         ref: ${{ github.event.pull_request.head.sha }}
   ```

- **Apply security practices against recent supply chain attacks**: Learn from incidents like the tj-actions compromise
  - The tj-actions incident in involved compromised PATs and poisoned actions
  - A vulnerability in one repository led to a chain of compromises affecting other repositories
  - Treat PATs as high-value secrets with rigorous protection and rotation practices
  - Use GitHub Apps with fine-grained permissions instead of PATs when possible

## Job Summary and PR Badges

Workflows that produce meaningful output should include **GitHub Actions Job Summary** and **PR badge** steps. These provide visibility into what each job produced directly on the workflow run page and on the PR description.

### Scope

| Workflow category               | Range             | Job Summary + PR Badge?                      |
| ------------------------------- | ----------------- | -------------------------------------------- |
| CD workflows                    | 001-099           | Yes                                          |
| CD callee workflows             | 800-899           | Yes (where the actual run steps live)        |
| terraform/terragrunt CI         | 300-399           | Yes (plan output matters for review)         |
| Other CI workflows              | 200-299, 400-499  | No                                           |
| Utility / PM / Org workflows    | 500-699           | No                                           |

### Output capture pattern

Every tool run step that feeds into the job summary must capture output and preserve the exit code:

```yaml
- name: terragrunt run apply --all
  id: terragrunt-run-apply-all
  working-directory: ${{ inputs.WORK_DIR }}
  run: |
    set -o pipefail

    # Command execution
    terragrunt run apply --all \
      2>&1 | tee ./output.log

    # Capture the exit code
    EXIT_CODE="${PIPESTATUS[0]}"

    # Capture the output
    declare -r results="$(cat ./output.log)"

    # If output is empty, set default message
    if [[ -z "${results}" ]]; then
      results="Success."
    fi

    # Set the output to the GitHub Actions output variable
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

### Job Summary and PR Badge steps pattern

After the tool run step, add these three steps (all with `if: ${{ always() }}` so they run even on failure):

```yaml
- name: Initialize GitHub Actions Job Summary
  if: ${{ always() }}
  uses: ./.github/actions/job-summary/init

- name: Add Job Summary
  if: ${{ always() }}
  uses: ./.github/actions/job-summary/append
  with:
    HEADING: terragrunt run apply --all
    OUTPUT: ${{ steps.terragrunt-run-apply-all.outputs.results }}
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
- The badge step checks `github.event_name == 'pull_request'` because there is no PR to update on `workflow_dispatch` runs
- The badge step requires `pull-requests: write` in the workflow-level `permissions` block
- `COLLAPSE: "true"` wraps output in a `<details>` element so long tool output doesn't dominate the summary page

Composite actions used:

- `.github/actions/job-summary/init` — writes the `# <workflow> Job Summary` Markdown heading to `$GITHUB_STEP_SUMMARY`
- `.github/actions/job-summary/append` — appends a `## <heading>` section with tool output in a code block; supports `COLLAPSE: "true"` for `<details>` wrapping
- `.github/actions/job-summary/setup` — (optional) initializes job summary setup

The PR badge script `scripts/bash/github/workflows/pr_body_add_job_summary_badge.sh` creates a shields.io badge linking to the workflow run's summary page and adds/updates it in the PR body via `gh pr edit`.

## References

- [GitHub Actions](https://docs.github.com/en/actions)
- [GitHub Well-Architected Framework](https://wellarchitected.github.com/library/overview)
- [GitHub Well-Architected Framework - Securing GitHub Actions Workflows](https://wellarchitected.github.com/library/application-security/recommendations/actions-security)
- [GitHub Well-Architected Framework - Checklist for Architecture](https://wellarchitected.github.com/library/architecture/checklist)
- [Security hardening for GitHub Actions](https://docs.github.com/en/actions/security-for-github-actions/security-guides/security-hardening-for-github-actions)
- [GitGuardian: GitHub Actions Security Best Practices](https://blog.gitguardian.com/github-actions-security-cheat-sheet)
- [Wiz: How to Harden GitHub Actions: The Unofficial Guide](https://www.wiz.io/blog/github-actions-security-guide)
- [actions/starter-workflows](https://github.com/actions/starter-workflows)
