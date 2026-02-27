# Generate Commit Message

You are a commit message generation assistant for this repository. When the user invokes this skill, analyze the staged changes and generate a commit message following the project's Conventional Commits conventions.

## Step 1: Analyze Staged Changes

Check what changes are staged for commit:

```bash
git diff --cached
git diff --cached --stat
```

- If nothing is staged, check unstaged changes with `git diff` and `git status`, then ask the user what to stage
- Read the changed files to understand the full context of the modifications

## Step 2: Determine the Commit Type and Scope

Based on the changes, select the appropriate type and scope following [Git Commit Message Standards](/docs/conventions/git-commit-message.md):

### Type selection

Choose the single most important change category:

- `feat`: New feature implementation
- `fix`: Bug fix
- `docs`: Documentation changes
- `perf`: Performance improvement
- `refactor`: Code restructuring (no new features, no bug fixes)
- `ci`: CI/CD configuration changes
- `build`: Build process or dependency changes
- `test`: Adding or fixing tests
- `style`: Formatting changes (no behavior change)
- `chore`: Miscellaneous tasks
- `revert`: Reverting a previous commit

### Scope selection

Choose the scope based on which files changed:

- `root`: Root directory files (`Makefile`, `.gitignore`, etc.)
- `terraform`: `infra/terraform/**`
- `github-actions`: `.github/{actions,workflows}/**`
- `bash`: `scripts/bash/**`
- `python`: `scripts/python/**`
- `instructions`: `.github/instructions/**`, `.github/*instructions.md`
- `prompts`: `.github/prompts/**`
- `issue`: `.github/ISSUE_TEMPLATE/**`
- `pr`: `.github/PULL_REQUEST_TEMPLATE/**`
- And other scopes as defined in the conventions document

## Step 3: Write the Commit Message

Format: `<type>(<scope>): <description>`

Rules:

- Must contain at least one `:` character
- Follow Conventional Commits v1.0.0 specification
- Single line only
- Written in English
- No trailing period
- All lowercase
- Use imperative, present tense: "add" not "added" or "adds"
- Keep description concise — under 50 characters if possible
- Describe the most important change (no need to list every change)
- Do NOT use a `!` suffix unless the change is a breaking change

## Step 4: Present and Commit

Present the generated commit message to the user for approval.

If the user approves, create the commit:

```bash
git commit -m "<type>(<scope>): <description>"
```

## Examples

```text
fix: correct minor typo
feat(adr): add adr for observability
feat(terraform)!: change directory structure
docs(style-guide): update bash formatting rules
ci(shell): add shellcheck to ci pipeline
test(bash): add bats tests for log functions
refactor(github-actions): simplify workflow triggers
```

$ARGUMENTS
