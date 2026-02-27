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

  # Create a temporary directory for the test
  TEST_DIR="$(mktemp -d)"
  export TEST_DIR

  # Change to the test directory
  cd "${TEST_DIR}" || exit 1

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

  # Remove the test directory and its contents
  rm -rf "${TEST_DIR}" 2>/dev/null || true

  # Unset test environment variables
  unset TEST_DIR GITHUB_ENV SCRIPT
}

# ============================================================================
# source_env_tool_versions.sh
# ============================================================================

# bats test_tags=unit_test
@test "source_env_tool_versions.sh errors: .env.tool-versions file not found" {
  run "${SCRIPT}"

  assert_failure
  assert_output --partial "Error: .env.tool-versions file not found in current directory"
}

# bats test_tags=unit_test
@test "source_env_tool_versions.sh errors: Empty .env.tool-versions file" {
  # Create an empty .env.tool-versions file
  touch "${TEST_DIR}/.env.tool-versions"

  run "${SCRIPT}"

  assert_failure
  assert_output --partial "Error: .env.tool-versions file is empty"

  # Check that GITHUB_ENV doesn't have any new content
  run cat "${GITHUB_ENV}"
  assert_output ""
}

# bats test_tags=unit_test
@test "source_env_tool_versions.sh works: Processes file and sets environment variables" {
  # Create a sample .env.tool-versions file
  cat >"${TEST_DIR}/.env.tool-versions" <<EOF
export NODE_VERSION="22.6.0"
export MARKDOWNLINT_CLI2_VERSION="0.14.0"
EOF

  run "${SCRIPT}"

  assert_success
  assert_output --partial "Successfully processed .env.tool-versions and exported variables to GITHUB_ENV"

  # Check if the variables were set in GITHUB_ENV
  run cat "${GITHUB_ENV}"
  assert_output --partial "NODE_VERSION=22.6.0"
  assert_output --partial "MARKDOWNLINT_CLI2_VERSION=0.14.0"
}

# bats test_tags=unit_test
@test "source_env_tool_versions.sh works: Handles comments and whitespace correctly" {
  # Create a .env.tool-versions file with comments and whitespace
  cat >"${TEST_DIR}/.env.tool-versions" <<EOF
# This is a comment
export NODE_VERSION="18.15.0" # Node.js version

# Another comment
export MARKDOWNLINT_CLI2_VERSION=0.14.0 # Markdownlint CLI version
EOF

  run "${SCRIPT}"

  assert_success
  assert_output --partial "Successfully processed .env.tool-versions and exported variables to GITHUB_ENV"

  # Check if the variables were set in GITHUB_ENV and comments were ignored
  run cat "${GITHUB_ENV}"
  assert_output --partial "NODE_VERSION=18.15.0"
  assert_output --partial "MARKDOWNLINT_CLI2_VERSION=0.14.0"
}
