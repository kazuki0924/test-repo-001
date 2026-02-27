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
  unset OWNER_REPO GH_ORG GH_REPO_NAME GITHUB_ENV SCRIPT
}

# ============================================================================
# set_owner_repo_vars.sh
# ============================================================================

# bats test_tags=unit_test
@test "set_owner_repo_vars.sh errors: OWNER_REPO environment variable not set" {
  unset OWNER_REPO

  run "${SCRIPT}"

  assert_failure
  assert_output --partial "OWNER_REPO environment variable is required"
}

# bats test_tags=unit_test
@test "set_owner_repo_vars.sh works: Extracts owner and repo names correctly" {
  export OWNER_REPO="test-org/test-repo"

  run "${SCRIPT}"

  assert_success
  assert_output --partial "Extracted owner 'test-org' and repo 'test-repo'"

  # Check if the variables were set in GITHUB_ENV
  run cat "${GITHUB_ENV}"
  assert_output --partial "GH_ORG=test-org"
  assert_output --partial "GH_REPO_NAME=test-repo"
}
