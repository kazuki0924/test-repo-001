---
name: create-github-actions
description: Style, standards, best practices, tips and tricks for writing GitHub Actions in this project
---

# Create GitHub Actions skills

Follow the steps below to help the user create GitHub Actions that are consistent with the style, standards, best practices, tips and tricks outlined in this repository.

- Step 1: Read through the GitHub Actions Style Guide in this repository located in docs/style-guide/github-actions.md to familiarize yourself with the specific conventions and best practices that this team follows when creating GitHub Actions
- Step 2: Review the existing GitHub Actions in this repository to understand the common patterns and practices used by the team
- Step 3: Determine if the GitHub Action you want to create requires bash or python scripting, and review the relevant sections of the style guides in docs/style-guide/** for best practices in those languages
- Step 4: If the third-party action seems outdated, consider updating all existing usages of that action to the latest version, and pinning it to a specific version

## Checklist

Before completing, verify all of the following:

- [ ] `actionlint` reports zero errors
- [ ] `eslint` reports zero errors for yaml files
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
