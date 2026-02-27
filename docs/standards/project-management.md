# Project Management Standards: GitHub Project and Issue Management

This document describes the standardized GitHub Project, Issue, Repository setups and workflows to automate and manage tasks effectively.

- [Project Management Standards: GitHub Project and Issue Management](#project-management-standards-github-project-and-issue-management)
  - [GitHub Issues](#github-issues)
  - [Issue templates](#issue-templates)
  - [Issue Types](#issue-types)
    - [Custom Issue Types](#custom-issue-types)
  - [Issue Development Field](#issue-development-field)
  - [Labels](#labels)
  - [Milestones](#milestones)
  - [GitHub Projects](#github-projects)
    - [Views](#views)
    - [Custom fields](#custom-fields)
      - [Status](#status)
      - [Requirements Level](#requirements-level)
      - [Urgency Level](#urgency-level)
      - [Due Date](#due-date)
  - [Priority](#priority)
  - [Efficiency](#efficiency)
  - [PR](#pr)
    - [PR templates](#pr-templates)
    - [How the Router Template works](#how-the-router-template-works)
  - [Automation workflows](#automation-workflows)
    - [Custom automation workflows](#custom-automation-workflows)
      - [Enforcing conventional commits with scope to PR titles](#enforcing-conventional-commits-with-scope-to-pr-titles)

## GitHub Issues

We use GitHub Issues to manage tasks and track progress.

## Issue templates

GitHub Web UI presents the following templates when you create Issues:

- [04-platform-feature.yml](/.github/ISSUE_TEMPLATE/04-platform-feature.yml) - For Platform feature tasks
- [05-platform-docs.yml](/.github/ISSUE_TEMPLATE/05-platform-docs.yml) - For Platform documentation tasks
- [06-platform-icebox.yml](/.github/ISSUE_TEMPLATE/06-platform-icebox.yml) - For Icebox(places for putting ideas for future work) items
- [01-stream-aligned-team-support-ticket.yml](/.github/ISSUE_TEMPLATE/01-stream-aligned-team-support-ticket.yml) - For requests from Stream-Aligned Teams

## Issue Types

Use GitHub Issue Types to categorize tasks.

### Custom Issue Types

In additions to default GitHub Issue Types, we use the custom standardized GitHub Issue Types that the [501-orgs-issues-create-recommended-types.yml](/.github/workflows/501-orgs-issues-create-recommended-types.yml) workflow creates

- The custom Issue Types are as follows:
  - **Icebox** (BLUE): Places for putting ideas for future work
  - **Inbox** (ORANGE): Support requests from Stream-Aligned Teams
  - **Documentation** (GREEN): Changes to documentation files
  - **Build** (ORANGE): Changes that affect the build process
  - **Chore** (GRAY): Miscellaneous tasks that don't fit into other categories
  - **CI** (PURPLE): Changes to CI configuration files and scripts
  - **Performance** (YELLOW): Code changes that improve performance
  - **Refactor** (CORAL): Code changes that neither fix a bug nor add a feature
  - **Style** (PINK): Changes that don't affect code behavior
  - **Test** (GREEN_LIME): Adding missing tests or correcting existing tests
- These Issue Types align with [Conventional Commit](https://www.conventionalcommits.org/en/v1.0.0) types for consistency across commits, branches, Issues, GitHub Projects, PRs, and release-notes
- Note that some Conventional Commit types are not used as Issue Types, such as `revert`, as they are more relevant to commit messages than Issue tracking and ticketing tasks
- Manage the Issue Types by maintaining the [501-orgs-issues-create-recommended-types.yml](/.github/workflows/501-orgs-issues-create-recommended-types.yml) workflow
- For prototyping Issue Types, use the following workflows:
  - [Create issue types](/.github/workflows/502-orgs-issues-create-type.yml)
  - [Update issue types](/.github/workflows/503-orgs-issues-update-type.yml)
  - [Delete issue types](/.github/workflows/504-orgs-issues-delete-type.yml)

## Issue Development Field

The `Development` field is a Field in GitHub Issues that shows which branch associates with the Issue.

- You **MUST** enforce setting this field to properly manage tickets leading to merging in this project.

> [!NOTE]
> You can create a branch and set the development field of the issue with the newly created branch using this single command:
> `gh issue develop`
---
> [!IMPORTANT]
> As stated below, there's a automation workflow that automatically comments the `gh issue develop` command with the branch name following our branch naming convention using the issue title.

## Labels

Use GitHub Labels enable filtering of Issues and PRs

- Use the `terraform` and `github provider` to create and manage labels and their descriptions
- Use [github/issue-labeler](https://github.com/github/issue-labeler) to automatically label Issues based on their titles and bodies
- Use [actions/labeler](https://github.com/actions/labeler) to automatically PRs based on the changed files

Label examples:

- **root**: use `root` label for issues and PRs that make changes to the files in root directory
- **Directories**:
  - e.g. `adr`, `nfr`, etc.
- **File names**:
  - e.g. `graphql`, etc.
- **External service names**:
  - e.g. `draw.io`, `aws`, `datadog`, `github` etc.
- **Internal service names**:
  - e.g. `platform`, `project-shop`, etc.
- **Team names**:
  - e.g. `platform-team`, `project`, etc.
- **Size**: Shows the size of the PR based on the number of lines changed
  - e.g. `size:S`, `size:M`, `size:L`, `size:XL`, etc.
- **General task categories**:
  - e.g. `template`, `help-wanted`, etc.

## Milestones

- Use GitHub Milestones to set due dates for groups of tasks
- For setting deadlines for a specific task, use the `Due Date` field in the GitHub Projects custom fields

## GitHub Projects

Use GitHub Projects for tracking task progression.

### Views

Create customized view to manage Project items effectively.

Here are some ideas for implementing customized views:

- **me(Board)**: Board filtered by `Assignee` to display tasks assigned to `@me` (the logged-in user)
- **not-me(Board)**: Board filtered by `Assignee` to display tasks not assigned to `@me` (the logged-in user)
- **team(Board)**: Board filtered by `Assignee` to display tasks assigned to the team
- **backlog(Table)**: Table view filtered by `Status` to display tasks in the `Icebox`, `Inbox`, `Todo`, and `Freezer` columns
- **roadmap(Roadmap)**: Roadmap view for visualizing the tasks with timelines

### Custom fields

Use these GitHub Projects custom fields to provide key information about tasks:

#### Status

Use the `Status` field to show the current state of tasks:

- **Icebox**: Places for putting ideas for future work
  - Use this to brainstorm ideas
- **Todo**: Work not yet started
  - Use this for backlog items
- **In Progress**: Work in progress
- **In Review**: Awaiting reviews
- **Done**: Completed work
- **Freezer**: Issues that have remained in the icebox for an extended period

#### Requirements Level

Use the `Requirements Level` field to distinguish between requirements and non-requirements(and categorize these non-requirements as well):

- **MUST**: Essential requirements
- **SHOULD**: Not required but it's a defacto standard, or it follows community best practices, etc.
- **Nice to have**: Nice to haves for the team
- **Want**: Nice to haves for a developer
- **Won't Do**: What we won't do
- **Nice to have**: Nice to haves for the team
- **Want**: Nice to haves for a developer
- **Won't Do**: What we won't do

#### Urgency Level

Use the `Urgency Level` field to show task urgency:

- **Urgent**: Do this now!
- **High**: Schedule action for this issue ASAP
- **Medium**: Schedule action for this issue soon
- **Low**: Handle this issue with other higher priority issues that are strongly related, otherwise when time allows

#### Due Date

Use the `Due Date` field to set deadlines for tasks.

## Priority

Rank tasks based on the matrix of `Requirements Level` and `Urgency Level` fields.

## Efficiency

Consider working on lower Urgency or Requirements Level tasks in conjunction with Higher Urgency Level or Requirements Level tasks if they are strongly related.

## PR

Use GitHub PRs for reviewing and closing tasks.

> [!NOTE]
> Don't set `Projects` Field and `Milestones` Field for PRs. We exclude PRs from GitHub Projects and Milestones to simplify ticket management.

### PR templates

We use a router-based template system for PRs to guide PR creators to the most appropriate template based on their changes:

- [Main PR Template Router](/.github/PULL_REQUEST_TEMPLATE.md) - Serves as an entry point that directs users to specific PR templates using query parameters

> [!WARNING]
> Never create PRs using the main PR template directly. Always use the specialized templates linked from the router template.

The router template provides links to specialized templates:

- [01-general-ja.md](/.github/PULL_REQUEST_TEMPLATE/01-general-ja.md) - Japanese template for general changes (including documentations mixed with code)
- [02-general-en.md](/.github/PULL_REQUEST_TEMPLATE/02-general-en.md) - English template for general changes (including documentations mixed with code)
- [03-docs-ja.md](/.github/PULL_REQUEST_TEMPLATE/03-docs-ja.md) - Japanese template for documentation specific changes
- [04-docs-en.md](/.github/PULL_REQUEST_TEMPLATE/04-docs-en.md) - English template for documentation specific changes

### How the Router Template works

1. User opens the `Preview` tab of the PR creation page
1. Within the `Preview` tab, the user can now click the links to the specialized templates
1. With the GitHub's query parameter functionality, PR templates are pre-selected and applied with values

> [!NOTE]
> The router displays a warning message when you don't select a template, prompting you to either restart the PR creation process or use the `gh pr create --template` command to specify a template.

## Automation workflows

We enable most of the default GitHub Project automation workflows to achieve the following:

- Creating a Issue will add Item to the Project with the `Todo` Status
- Merging a PR will move the Project Item to the `Done` Status
- If the Project Item moves to the `Done` Status, close the Issue

### Custom automation workflows

Our repositories have GitHub Actions workflows to automate processes not covered by the default workflows and enforce standards for managing tickets via GitHub Projects.

- **Cost Optimization**: We combine jobs for cost effectiveness and to avoid exceeding the GitHub Actions free tier limits by event triggers

Here are some examples of the workflows we use:

- [401-utils-on-issue-create.yml](/.github/workflows/401-utils-on-issue-create.yml): Labels Issue
- [402-utils-on-issue-typed.yml](/.github/workflows/402-utils-on-issue-typed.yml): Comments branch creation commands to Issue, etc.
- [403-utils-on-branch-create.yml](/.github/workflows/403-utils-on-branch-create.yml): Sets Project Item Status Field to `In Progress`, etc.
- [404-utils-on-pr-create.yml](/.github/workflows/404-utils-on-pr-create.yml): Overwrites PR title based on branch name, etc.
- [405-utils-on-pr-review-requested.yml](/.github/workflows/405-utils-on-pr-review-requested.yml): Sets Project Item Status Field to `In Review`, etc.

#### Enforcing conventional commits with scope to PR titles

With [403-utils-on-branch-create.yml](/.github/workflows/403-utils-on-branch-create.yml) and [404-utils-on-pr-create.yml](/.github/workflows/404-utils-on-pr-create.yml), we achieve enforcing conventional commits with scope to PR titles by:

- Validating the branch name against the branch naming convention and fail if it doesn't match
- From the branch name we extract the type, scope, and description and overwrite the PR title with them in the following format: `type(scope): description`

By doing so, we can automatically categorize the changes in the release notes.
