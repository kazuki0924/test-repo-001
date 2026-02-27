# Git Branch Naming Conventions

- This convention is originally based on [AWS Prescriptive Guidance: Branches in a GitHub Flow strategy](https://docs.aws.amazon.com/prescriptive-guidance/latest/choosing-git-branch-approach/branches-in-a-git-hub-flow-strategy.html) with the following changes:
  - Use lowercase letters and hyphens (`-`) to separate words instead of underscores (`_`)
  - Add prefix patterns corresponding to [Conventional Commits v1.0.0](https://www.conventionalcommits.org/en/v1.0.0/)' types
    - This is for automatically generating GitHub PR titles based on branch names to enforce Conventional Commits in main branches as PR titles essentially becomes commit messages when they get squash merged
  - Include issue numbers in branch names to link branches to issues
  - Add a scope to the branch name to show the area of the codebase affected by the changes
  - Add a description to the branch name to provide a brief summary of the changes

## Feature branch

- **Description**: A branch for implementing new features
- **Corresponding Issue Type**: `Feature`
- **Naming convention**: `feat/issue-<issue-number>/<scope>-<description>`
  - e.g. `feat/issue-1234/terraform-add-new-feature`

## Bugfix branch

- **Description**: A branch for fixing bugs
- **Corresponding Issue Type**: `Bug`
- **Naming convention**: `fix/issue-<issue-number>/<scope>-<description>`
  - e.g. `fix/issue-1234/terraform-fix-bug-in-feature`

## Documentation branch

- **Description**: A branch for documentation changes
- **Corresponding Issue Type**: `Documentation`
- **Naming convention**: `docs/issue-<issue-number>/<scope>-<description>`
  - e.g. `docs/issue-1234/root-update-readme`

## Performance branch

- **Description**: A branch for code changes that improve performance
- **Corresponding Issue Type**: `Performance`
- **Naming convention**: `perf/issue-<issue-number>/<scope>-<description>`
  - e.g. `perf/issue-1234/db-optimize-database`

## Refactor branch

- **Description**: A branch for code changes that neither fix a bug nor add a feature
- **Corresponding Issue Type**: `Refactor`
- **Naming convention**: `refactor/issue-<issue-number>/<scope>-<description>`
  - e.g. `refactor/issue-1234/auth-simplify-logic`

## CI branch

- **Description**: A branch for changes to CI/CD configuration files and scripts (e.g., GitHub Actions)
- **Corresponding Issue Type**: `CI`
- **Naming convention**: `ci/issue-<issue-number>/<scope>-<description>`
  - e.g. `ci/issue-1234/docs-add-markdownlint`

## Build branch

- **Description**: A branch for changes that affect the build process, dependencies or devcontainers
- **Corresponding Issue Type**: `Build`
- **Naming convention**: `build/issue-<issue-number>/<scope>-<description>`
  - e.g. `build/issue-1234/devcontainer-add-gh`

## Test branch

- **Description**: A branch for adding missing tests or correcting existing tests
- **Corresponding Issue Type**: `Test`
- **Naming convention**: `test/issue-<issue-number>/<scope>-<description>`
  - e.g. `test/issue-1234/bats-add-tests-for-feature`

## Style branch

- **Description**: A branch for changes that doesn't affect the behaviors of the code (white-space, formatting, missing semi-colons, etc.)
- **Corresponding Issue Type**: `Style`
- **Naming convention**: `style/issue-<issue-number>/<scope>-<description>`
  - e.g. `style/issue-1234/terraform-fix-code-formatting`

## Chore branch

- **Description**: A branch for other miscellaneous tasks that don't fit into the other categories
- **Corresponding Issue Type**: `Chore`
- **Naming convention**: `chore/issue-<issue-number>/<scope>-<description>`
  - e.g. `chore/issue-1234/github-update-dependabot-config`

## Revert branch

- **Description**: A branch for reverting a previous commit
- **Corresponding Issue Type**: None. This branch type is not used as an Issue Type
- **Naming convention**: `revert/issue-<issue-number>/<scope>-<description>`
  - e.g. `revert/issue-1234/terraform-revert-problematic-feature`
