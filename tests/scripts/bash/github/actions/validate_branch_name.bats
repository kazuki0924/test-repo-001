#!/usr/bin/env bats
# shellcheck disable=SC2030,SC2031

# bats file_tags=actions

# Load bats libraries
bats_load_library bats-support/load.bash
bats_load_library bats-assert/load.bash
bats_load_library bats-mock/stub.bash

# Setup environment for tests
setup() {
  BATS_TMPDIR="$(mktemp -d)"
  export BATS_TMPDIR

  # Create a temporary file to simulate GITHUB_ENV
  GITHUB_ENV="$(mktemp)"
  export GITHUB_ENV

  # source the script to test
  # trim the '/tests' prefix from the filename
  # shellcheck disable=SC2154
  REMOVE_TESTS_PREFIX="${BATS_TEST_FILENAME//\/tests/}"
  # replace '.bats' with '.sh'
  REPLACE_EXTENSION="${REMOVE_TESTS_PREFIX//.bats/.sh}"
  if [[ -f "${REPLACE_EXTENSION}" ]]; then
    export SCRIPT="${REPLACE_EXTENSION}"
  else
    echo "Error: File '${REPLACE_EXTENSION}' not found. Aborting." >&2
    exit 1
  fi
}

# Clean up after tests
teardown() {
  # Remove the temporary GITHUB_ENV file
  rm -f "${GITHUB_ENV}" 2>/dev/null || true

  # Unset test environment variables
  unset BRANCH_NAME GITHUB_ENV SCRIPT
}

# ============================================================================
# validate_branch_name.sh
# ============================================================================

# bats test_tags=unit_test
@test "validate_branch_name.sh errors: BRANCH_NAME environment variable not set" {
  # Explicitly unset BRANCH_NAME for this test
  unset BRANCH_NAME

  run bash "${SCRIPT}"

  assert_failure 1
  assert_output --partial "Error: BRANCH_NAME environment variable is required"
}

# bats test_tags=unit_test
@test "validate_branch_name.sh works: Valid Feature branch name" {
  export BRANCH_NAME="feat/issue-123/terraform-implement-new-feature"

  run bash "${SCRIPT}"

  assert_success
  assert_output --partial "Branch name '${BRANCH_NAME}' is valid"
}

# bats test_tags=unit_test
@test "validate_branch_name.sh works: Valid Fix branch name" {
  export BRANCH_NAME="fix/issue-456/terraform-fix-critical-bug"

  run bash "${SCRIPT}"

  assert_success
  assert_output --partial "Branch name '${BRANCH_NAME}' is valid"
}

# bats test_tags=unit_test
@test "validate_branch_name.sh works: Valid Documentation branch name" {
  export BRANCH_NAME="docs/issue-789/k8s-update-manual"

  run bash "${SCRIPT}"

  assert_success
  assert_output --partial "Branch name '${BRANCH_NAME}' is valid"
}

# bats test_tags=unit_test
@test "validate_branch_name.sh errors: Invalid branch name format" {
  export BRANCH_NAME="feat/invalid-format"

  run bash "${SCRIPT}"

  assert_failure 1
  assert_output --partial "Error: Branch name '${BRANCH_NAME}' doesn't follow our naming convention"
}

# bats test_tags=unit_test
@test "validate_branch_name.sh errors: Invalid branch prefix" {
  export BRANCH_NAME="invalid/issue-123/something"

  run bash "${SCRIPT}"

  assert_failure 1
  assert_output --partial "Error: Invalid branch prefix: 'invalid'"
}

# bats test_tags=unit_test
@test "validate_branch_name.sh errors: Missing issue number" {
  export BRANCH_NAME="feat/no-issue/feature"

  run bash "${SCRIPT}"

  assert_failure 1
  assert_output --partial "Error: Branch name '${BRANCH_NAME}' doesn't follow our naming convention"
}
