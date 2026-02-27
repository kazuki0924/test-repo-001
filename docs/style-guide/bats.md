# bats Style Guide

This guide outlines the style, standards, best practices, tips and tricks for writing BATS (Bash Automated Testing System) tests in this project.

- [bats Style Guide](#bats-style-guide)
  - [Structure](#structure)
  - [Setup and teardown](#setup-and-teardown)
  - [Suite setup and teardown](#suite-setup-and-teardown)
  - [Tagging](#tagging)
  - [Testing functions](#testing-functions)
    - [Group related tests](#group-related-tests)
    - [Naming conventions](#naming-conventions)
    - [Test case structure](#test-case-structure)
  - [Mocking](#mocking)
    - [Basic stubbing](#basic-stubbing)
    - [Sequential invocation patterns](#sequential-invocation-patterns)
    - [Returning success/failure](#returning-successfailure)
    - [Using test fixtures](#using-test-fixtures)
    - [Sequence-based stubbing](#sequence-based-stubbing)
  - [Assertions](#assertions)
    - [Asserting JSON output](#asserting-json-output)
  - [Aligning with bash Style Guide](#aligning-with-bash-style-guide)
  - [Best Practices](#best-practices)
  - [References](#references)

## Structure

Each bats test file should follow this general structure:

```bash
#!/usr/bin/env bats
# shellcheck disable=SC2030,SC2031

# bats file_tags=<<category>>

# Load required libraries
bats_load_library bats-support/load.bash
bats_load_library bats-assert/load.bash
bats_load_library bats-mock/stub.bash

# Setup environment for tests
setup() {
}

# Clean up after tests
teardown() {
}

# ============================================================================
# Function Group 1
# ============================================================================

# Test cases for Function Group 1...

# ============================================================================
# Function Group 2
# ============================================================================

# Test cases for Function Group 2...
```

- **shellcheck disable**: Disable warnings that are false positives in the context of BATS tests
- **File tags**: Use `bats file_tags=<<category>>` to categorize the test file
- **Load libraries**: Load required BATS libraries at the beginning of the file
- **Setup and teardown**: Use `setup()` and `teardown()` functions to manage test environment and cleanup
- **Test cases**: Group related tests under clear section headers

## Setup and teardown

The `setup()` function runs before each test case and should:

- Create a temporary directory and set `BATS_TMPDIR`
- Set environment variables
- Source the script to test
- Initialize any other required state

```bash
setup() {
  # Common setup for all tests
  BATS_TMPDIR="$(mktemp -d)"
  export BATS_TMPDIR

  # Skip logging in tests
  export SKIP_LOG=1

  # Source the script to test (or set SCRIPT for GitHub Actions)
  # trim the '/tests' prefix from the filename
  REMOVE_TESTS_PREFIX="${BATS_TEST_FILENAME//\/tests/}"
  # replace '.bats' with '.sh'
  REPLACE_EXTENSION="${REMOVE_TESTS_PREFIX//.bats/.sh}"
  if [[ -f "${REPLACE_EXTENSION}" ]]; then
    source "${REPLACE_EXTENSION}"
    # For GitHub Actions scripts:
    # export SCRIPT="${REPLACE_EXTENSION}"
  else
    echo "Error: File '${REPLACE_EXTENSION}' not found. Aborting." >&2
    exit 1
  fi

  # Set up test-specific environment variables
  export TEST_VAR="test_value"
}
```

The `teardown()` function runs after each test case and should:

- Clean up any resources created during setup or the test
- Unstub mocked commands
- Unset environment variables

```bash
teardown() {
  # Unstub all stubbed commands
  # Unstub the 'gh' command first
  unstub gh 2>/dev/null || true
  # Next, unstub the 'jq' command
  unstub jq 2>/dev/null || true

  # Remove temporary files/directories
  rm -f "${GITHUB_ENV}" 2>/dev/null || true
  rm -rf "${BATS_TMPDIR}" 2>/dev/null || true

  # Unset test environment variables
  unset VAR1 VAR2 GITHUB_ENV SCRIPT
}
```

## Suite setup and teardown

Each directory containing BATS test files should include a `setup_suite.bash` file to handle suite-level setup and teardown operations. This file is automatically called by BATS when running tests against specific files in that directory.

```bash
#!/usr/bin/env bash

setup_suite() {
  # Suite-level setup code that runs once before any tests

  :  # No-op when you don't need setup
}

teardown_suite() {
  # Suite-level teardown that runs once after all tests complete

  # Remove all temporary files
  rm -rf /tmp/*
}
```

- **setup_suite()**: Runs once before any tests in the suite execute
- **teardown_suite()**: Runs once after all tests in the suite complete

The suite-level functions work well for:

- Initializing shared test fixtures
- Setting up database connections
- Installing dependencies for all tests
- Performing global cleanup after all tests have run

## Tagging

Use tags to categorize tests and allow selective execution:

- **File tags**: Used to categorize the entire test file

  ```bash
  # bats file_tags=something
  ```

  Common file tag categories:

  - `workflows`: Tests for GitHub Action workflow scripts
  - `actions`: Tests for GitHub action scripts
  - `shared`: Tests for shared library functions

- **Test tags**: Used to categorize individual tests

  ```bash
  # bats test_tags=unit_test
  @test "function_name() works: specific case" {
    # Test implementation
  }
  ```

  Common test tag categories:

  - `unit_test`: Tests for individual functions
  - `integration_test`: Tests that verify interactions between components

## Testing functions

### Group related tests

Organize tests by function using clear section headers:

```bash
# ============================================================================
# function_name()
# ============================================================================
```

For small or simple scripts that don't have a main function, use the script file name:

```bash
# ============================================================================
# file_name.sh
# ============================================================================
```

### Naming conventions

Test cases should have descriptive names following this pattern:

- `function_name() works: <description of success case>`
- `function_name() errors: <description of error case>`

For script testing:

- `script_name.sh works: <description of success case>`
- `script_name.sh errors: <description of error case>`

Examples:

```bash
@test "get_project_id() works: Returns correct project ID" { ... }
@test "get_project_id() errors: No project found" { ... }
@test "sanitize_title() works: Handles special characters" { ... }
@test "extract_issue_number_from_branch_name.sh errors: BRANCH_NAME environment variable not set" { ... }
```

### Test case structure

Each test case should generally follow the following structure:

```bash
@test "get_project_items() works: Returns Project and Item IDs" {
  # 1. Set up test-specific environment
  export ISSUE_NUMBER=42

  # 2. Define fixtures
  get_project_items_response="${BATS_TEST_DIRNAME}/fixtures/project/get_project_items_response_with_project.json"

  # 3. Mock external commands
  stub gh \
    "api graphql * : cat ${get_project_items_response}"

  # 4. Run the function under test
  run get_project_items

  # 5. Assert expectations
  assert_success
  assert_output --partial "PVT_kwDOBNoyCc4A2cvE"
  assert_output --partial "PVTI_lADOBNoyCc4A2cvEzgZviMU"
}
```

1. **Setup test-specific environment** (if needed)
1. **Define fixtures** (if needed)
1. **Mock external commands** (if needed)
1. **Run the function under test**
1. **Assert expectations**

## Mocking

Use `bats-mock` to stub external commands and control their behavior:

### Basic stubbing

```bash
stub command \
  "arg1 arg2 : echo 'output'"
```

### Sequential invocation patterns

```bash
stub command \
  "pattern1 : action1" \
  "pattern2 : action2" \
  "pattern3 : action3"
```

### Returning success/failure

```bash
# Success with output
stub gh \
  "api * : cat ${success_response}"

# Failure with error message
stub gh \
  "api * : cat ${error_response} >&2 && exit 1"
```

### Using test fixtures

Store test fixtures in the `fixtures` directory under each test category:

```bash
# Define fixture path
get_project_items_response="${BATS_TEST_DIRNAME}/fixtures/project/get_project_items_response_with_project.json"

# Use fixture
stub gh \
  "api * : cat ${get_project_items_response}"
```

Organize fixtures in subdirectories by context:

- `fixtures/project/` - Project-related responses
- `fixtures/issue_type/` - Issue type-related responses
- `fixtures/error/` - Error responses
...

### Sequence-based stubbing

For sequential calls to the same command with different patterns:

```bash
# Different responses for different queries
stub gh \
  "api graphql * : cat ${get_project_items_response}" \
  "api graphql * : cat ${get_project_status_response}"
```

For sequential calls to the same command with the same pattern:

```bash
# First call returns success, second call fails
stub jq \
  "-r * : echo 'first result'" \
  "-r * : exit 1"
```

Prefer simpler patterns for better readability and maintainability:

```bash
# Preferred: Simple pattern
stub gh \
  "api graphql * : cat ${response_file}"
```

Avoid overly verbose patterns with implementation details that make tests harder to read and maintain:

```bash
# Don't do this:
stub gh \
  "api --method POST -H 'Content-Type: application/json' -f query=@path/to/query.graphql * : cat ${response_file}"
```

## Assertions

Use `bats-assert` for clear test assertions:

```bash
# Assert success/failure
assert_success
assert_failure

# Assert exact output
assert_output "expected output"

# Assert partial output
assert_output --partial "substring"

# Assert specific exit code
[[ "${status}" -eq 2 ]]

# Assert value
assert [[ "${variable}" == "expected value" ]]
```

### Asserting JSON output

When testing functions that output JSON, use `jq` to parse and assert specific fields:

```bash
run jq -r '.field' <<< "${output}"
assert_output "expected value"
```

## Aligning with bash Style Guide

The bats tests should align with the standards set in the bash style guide

## Best Practices

1. **Test one thing per test case**: Each test should focus on a specific behavior or case
1. **Use fixtures for test data**: Store test data in fixture files rather than embedding large data structures in test code. Organize fixtures into subdirectories by context
1. **Be specific with assertions**: Assert what you expect to see, avoid overly generic assertions
1. **Test both success and failure paths**: Ensure all functions have tests for error conditions
1. **Mock external dependencies**: Use stubbing to isolate the code under test from external services
1. **Maintain idempotency**: Tests should not depend on the results of other tests and should be runnable in any order
1. **Use clear, descriptive test names**: The test name should describe the use case and the expected outcome
1. **Keep tests fast**: Avoid unnecessary operations that slow down the test suite
1. **Follow consistent patterns**: Maintain consistency across all test files to improve maintainability
1. **Skip logging in tests**: Set `SKIP_LOG=1` in the setup function to prevent unnecessary logging output during tests
1. **Clean up properly**: Ensure you clean all temporary files and unstub all commands in the teardown function
1. **Test edge cases**: Include tests for boundary conditions and unexpected inputs
1. **Keep stubs simple**: When stubbing long commands (e.g. `gh` commands), use simplified patterns like `api *` or `api graphql *` rather than verbose patterns with implementation details. This improves readability and makes tests more robust against implementation changes
1. **Test string manipulations thoroughly**: For functions that manipulate strings, test with different input patterns, special characters, edge cases (empty strings, long strings), and case sensitivity
1. **Focus on behavior, not implementation**: Tests should verify what a function does, not how it does it. This allows refactoring the implementation (e.g., from external commands to parameter expansion) without changing tests
1. **Unit tests and integration tests**: Use `unit_test` and `integration_test` tags to differentiate between unit tests (testing individual functions) and integration tests (testing interactions between components)

## References

- [Bats](https://bats-core.readthedocs.io/en/stable/)
- [Bats-assert](https://github.com/bats-core/bats-assert)
- [Bats-mock](https://github.com/jasonkarns/bats-mock)
