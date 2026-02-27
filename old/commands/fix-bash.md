# Fix All Bash Scripts

You are a bash script quality assurance assistant for this repository. When the user invokes this skill, systematically validate and fix all bash scripts and their BATS tests against the project's style guides and tooling requirements.

## Step 1: Run BATS Tests

Run the BATS test suite and fix any failing tests iteratively:

```bash
make bats
```

- If tests fail, read the failing test file and the corresponding source script
- Identify the root cause by comparing against the [BATS Style Guide](/docs/style-guide/bats.md)
- Fix the issue in the source script or the test, then re-run until all tests pass
- Do NOT mock standard binaries (sed, grep, etc.) in tests — only mock external API calls (e.g., `gh`, `curl`)

## Step 2: Run Code Coverage

After all tests pass, generate and report coverage:

```bash
make kcov
cat ./tests/scripts/bash/coverage.json
```

- Report the coverage percentage to the user
- If coverage is below the threshold defined in CI, identify uncovered lines and suggest tests

## Step 3: Lint All Bash Scripts

Run `shellcheck` on every `.sh` file:

```bash
find ./scripts -name "*.sh" -exec shellcheck {} +
```

- Fix all shellcheck warnings and errors
- Pay special attention to:
  - SC2250: Prefer `${var}` over `$var`
  - Quoting issues (always double-quote variables and command substitutions)
  - Unused variables

## Step 4: Validate Against Bash Style Guide

Read [Bash Style Guide](/docs/style-guide/bash.md) and audit every `.sh` file under `./scripts/` for compliance:

- **Structure**: Verify each script follows the required structure:
  1. `#!/usr/bin/env bash` shebang
  1. Description comment block (English and Japanese)
  1. `set -Eeuo pipefail` strict mode
  1. `shopt -s failglob nullglob` and version-guarded `inherit_errexit` (Bash 4.4+ check)
  1. `IFS=$'\n\t'`
  1. Source shared functions
  1. Function definitions
  1. `main()` function
  1. Guard: `if [[ "${BASH_SOURCE[0]}" == "${0}" ]]; then main; fi`
- **Naming**: `snake_case` for files/functions/variables, `UPPER_SNAKE_CASE` for constants
- **Functions**: No `function` keyword, K&R braces, `local`/`declare -r` for scoped variables, `exit 1` on errors (not `return 1`)
- **Error handling**: `if ! command; then ... exit 1; fi` pattern (not `|| { ... }`)
- **Sourcing**: Use `source "$(dirname "${BASH_SOURCE[0]}")/../../lib/log.sh"` pattern
- **Parameter expansion**: Prefer bash parameter expansion over external commands (sed, awk, etc.)
- **Variables**: Always wrap with `{}` including `${1}`, `${2}`, `${@}`
- **No temporary files**: Avoid creating temporary files in scripts

## Step 5: Validate BATS Tests Against Style Guide

Read [BATS Style Guide](/docs/style-guide/bats.md) and audit every `.bats` file under `./tests/` for compliance:

- **Structure**: Verify shebang, `shellcheck disable=SC2030,SC2031`, file tags, library loading, setup/teardown
- **Test naming**: `function_name() works: <description>` or `function_name() errors: <description>`
- **Test structure**: Setup → Fixtures → Mocks → Run → Assert (5-step pattern)
- **Mocking**: Use simple stub patterns (`api *` not verbose command patterns)
- **Assertions**: Use `bats-assert` functions (`assert_success`, `assert_failure`, `assert_output`)
- **Fixtures**: Store test data in `fixtures/` subdirectories, not inline
- **Cleanup**: Ensure teardown unstubs all commands and removes temp files

## Checklist

Before completing, verify all of the following:

- [ ] `make bats` passes with zero failures
- [ ] `make kcov` coverage meets the CI threshold
- [ ] `shellcheck` reports zero warnings/errors on all `.sh` files
- [ ] All scripts follow the bash style guide structure
- [ ] All tests follow the BATS style guide structure
- [ ] No `function` keyword used in function definitions
- [ ] All variables wrapped with `{}`
- [ ] No temporary files created in scripts
- [ ] Error handling uses `if ! command; then` pattern
- [ ] Parameter expansion used instead of external commands where possible

$ARGUMENTS
