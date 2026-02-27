# Standards: Git Commit Messages

Use the [Conventional Commits v1.0.0](https://www.conventionalcommits.org/en/v1.0.0/) specification for commit messages as described below

## Conventional Commit specification v1.0.0

``` text
<type>[optional scope]: <description>
```

### Type

The `<type>` must be one of the following lowercase keywords:

- **feat**: Implementation of new features
- **fix**: Bug fixes
- **docs**: Documentation changes
- **perf**: Code changes that improve performance
- **refactor**: Code changes that neither fix a bug nor add a feature
- **ci**: Changes to CI configuration files and scripts (e.g., GitHub Actions)
- **build**: Changes that affect the build process, dependencies, or devcontainers
- **test**: Adding missing tests or correcting existing tests
- **style**: Changes that don't affect the behaviors of the code (white-space, formatting, missing semi-colons, etc.)
- **chore**: Other miscellaneous tasks that don't fit into the other categories
- **revert**: Reverting a previous commit

### Scope (Optional)

- The `[optional scope]` provides contextual information about the commit
- It should be a noun enclosed in parentheses, describing the section of the codebase affected

#### `<type>[scope]` examples

- `feat`/`perf`/`refactor`/`test`/`style`:
  - `feat(root)`: Changes made to files in the root of the project, e.g., `Makefile`, `.gitignore`, etc.
  - `feat(terraform)`: Changes made to `infra/terraform/**`, etc.
  - `feat(k8s)`: Changes made to `infra/k8s/**`, etc.
  - `feat(ansible)`: : Changes made to `infra/ansible/**`, etc.
  - `feat(probot)`: Changes made to `infra/probot/**`, etc.
  - `feat(slack)`: Changes made to `infra/slack/**`, etc.
  - `feat(github-actions)`: Changes made to `.github/{actions,workflows}/**`, etc.
  - `feat(bash)`: Changes made to `scripts/bash/**`, etc.
  - `feat(python)`: Changes made to `scripts/python/**`, etc.
  - `feat(vscode)`: Changes made to `.vscode/**`, etc.
  - `feat(idea)`: Changes made to `.idea/**`, etc.
- `docs`:
  - `docs(root)`: Changes made to `README.md` in the root of the project, etc.
  - `docs(issue)`: Changes made to `.github/ISSUE_TEMPLATE/**`, etc.
  - `docs(pr)`: Changes made to `.github/PULL_REQUEST_TEMPLATE/**`, `.github/PULL_REQUEST_TEMPLATE.md`, etc.
  - `docs(instructions)`: Changes made to `.github/instructions/**`, `.github/*instructions.md` etc.
  - `docs(prompts)`: Changes made to `.github/prompts/**`, etc.
  - `docs(adr)`: Changes made to `docs/adr/**`, etc.
  - `docs(nfr)`: Changes made to `docs/nfr/**`, etc.
  - `docs(conventions)`: Changes made to `docs/conventions/**`, etc.
  - `docs(manuals)`: Changes made to `docs/manuals/**`, etc.
  - `docs(standards)`: Changes made to `docs/standards/**`, etc.
  - `docs(style-guide)`: Changes made to `docs/style-guide/**`, etc.
  - `docs(images)`: Changes made to `docs/images/**`, etc.
- `fix`:
  - `fix(root)`: Fix files in the root of the project, e.g., `Makefile`, `.gitignore`, etc.
  - `fix(terraform)`: Fix files in `infra/terraform/**`, etc.
  - `fix(k8s)`: Fix files in `infra/k8s/**`, etc.
  - `fix(ansible)`: : Fix files in `infra/ansible/**`, etc.
  - `fix(probot)`: Fix files in `infra/probot/**`, etc.
  - `fix(github-actions)`: Fix files in `.github/{actions,workflows}/**`, etc.
  - `fix(bash)`: Fix files in `scripts/bash/**`, etc.
  - `fix(python)`: Fix files in `scripts/python/**`, etc.
  - `fix(vscode)`: Fix files in `.vscode/**`, etc.
  - `fix(idea)`: Fix files in `.idea/**`, etc.
  - `fix(root)`: Fix files in `README.md` in the root of the project, etc.
  - `fix(issue)`: Fix files in `.github/ISSUE_TEMPLATE/**`, etc.
  - `fix(pr)`: Fix files in `.github/PULL_REQUEST_TEMPLATE/**`, `.github/PULL_REQUEST_TEMPLATE.md`, etc.
  - `fix(instructions)`: Fix files in `.github/instructions/**`, `.github/*instructions.md` etc.
  - `fix(prompts)`: Fix files in `.github/prompts/**`, etc.
  - `fix(adr)`: Fix files in `docs/adr/**`, etc.
  - `fix(nfr)`: Fix files in `docs/nfr/**`, etc.
  - `fix(conventions)`: Fix files in `docs/conventions/**`, etc.
  - `fix(manuals)`: Fix files in `docs/manuals/**`, etc.
  - `fix(standards)`: Fix files in `docs/standards/**`, etc.
  - `fix(style-guide)`: Fix files in `docs/style-guide/**`, etc.
  - `fix(images)`: Fix files in `docs/images/**`, etc.
- `ci`
  - `ci(cd)`: Changes made to `.github/workflows/NNN-cd-*.yml`, etc.
  - `ci(terraform)`: Changes made to `.github/workflows/NNN-ci-terraform.yml`, etc.
  - `ci(k8s)`: Changes made to `.github/workflows/NNN-ci-k8s.yml`, etc.
  - `ci(ansible)`: Changes made to `.github/workflows/NNN-ci-ansible.yml`, etc.
  - `ci(docs)`: Changes made to `.github/workflows/NNN-ci-docs.yml`, etc.
  - `ci(shell)`: Changes made to `.github/workflows/NNN-ci-shell.yml`, etc.
  - `ci(python)`: Changes made to `.github/workflows/NNN-ci-python.yml`, etc.
  - `ci(dockerfile)`: Changes made to `.github/workflows/NNN-ci-dockerfile.yml`, etc.
  - `ci(json)`: Changes made to `.github/workflows/NNN-ci-json.yml`, etc.
  - `ci(yaml)`: Changes made to `.github/workflows/NNN-ci-yaml.yml`, etc.
  - `ci(graphql)`: Changes made to `.github/workflows/NNN-ci-graphql.yml`, etc.
  - `ci(common)`: Changes made to `.github/workflows/NNN-ci-common.yml`, etc.
  - `ci(utils)`: Changes made to `.github/workflows/NNN-utils-*.yml`, etc.
  - `ci(orgs)`: Changes made to `.github/workflows/NNN-ci-orgs-*.yml`, etc.
- `build`
  - `build(devcontainers)`: Changes made to `.devcontainer/**`, etc.
- `chore`
  - `chore(deps)`: Changes made to `package.json`, `requirements.txt`, `Pipfile`, `Pipfile.lock`, etc.

### Description

- The `<description>` is a short, imperative, present-tense summary of the code changes.
  - Use the imperative, present tense: "change" not "changed" nor "changes"
  - Don't capitalize the first letter
  - No dot (`.`) at the end
- Keep the `<description>` concise and under 50 characters if possible

### BREAKING CHANGE

- A commit that appends a ! after the type/scope, introduces a breaking change
- A BREAKING CHANGE can be part of commits of any type

### Conventional Commit 1.0.0 Examples

**Simple Fix:**
fix: correct minor typo
**New Feature with Scope:**
feat(adr): add adr for observability
**Breaking Change:**
feat(terraform)!: changed directory structure
