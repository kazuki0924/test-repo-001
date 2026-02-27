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
  unset BRANCH_NAME ISSUE_NUMBER GITHUB_ENV SCRIPT
}

# ============================================================================
# extract_issue_number_from_branch_name.sh
# ============================================================================

# bats test_tags=unit_test
@test "extract_issue_number_from_branch_name.sh errors: BRANCH_NAME environment variable not set" {
  # Explicitly unset BRANCH_NAME for this test
  unset BRANCH_NAME

  run bash "${SCRIPT}"

  assert_failure
  assert_output --partial "Error: BRANCH_NAME environment variable is required"
}

# bats test_tags=unit_test
@test "extract_issue_number_from_branch_name.sh works: Extracts issue number from feature branch" {
  export BRANCH_NAME="feat/issue-123/terraform-implement-new-feature"

  run bash "${SCRIPT}"

  assert_success
  assert_output --partial "GitHub Issue number 123 extracted from branch name"

  # Check if the ISSUE_NUMBER was set in GITHUB_ENV
  run cat "${GITHUB_ENV}"
  assert_output --partial "ISSUE_NUMBER=123"
}

# bats test_tags=unit_test
@test "extract_issue_number_from_branch_name.sh works: Extracts issue number from bugfix branch" {
  export BRANCH_NAME="fix/issue-456/terraform-fix-critical-bug"

  run bash "${SCRIPT}"

  assert_success
  assert_output --partial "GitHub Issue number 456 extracted from branch name"

  # Check if the ISSUE_NUMBER was set in GITHUB_ENV
  run cat "${GITHUB_ENV}"
  assert_output --partial "ISSUE_NUMBER=456"
}

# bats test_tags=unit_test
@test "extract_issue_number_from_branch_name.sh errors: Branch name missing issue-NUMBER pattern" {
  export BRANCH_NAME="feat/hoge"

  run bash "${SCRIPT}"

  assert_failure
  assert_output --partial "Error: No GitHub Issue number found in branch name"
}
