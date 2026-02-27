#!/usr/bin/env bats
# shellcheck disable=SC2030,SC2031

# bats file_tags=shared

# Load bats-assert and bats-mock libraries
bats_load_library bats-support/load.bash
bats_load_library bats-assert/load.bash
bats_load_library bats-mock/stub.bash

# Setup environment for tests
setup() {
  BATS_TMPDIR="$(mktemp -d)"
  export BATS_TMPDIR

  # Skip logging in tests
  export SKIP_LOG=1

  # source the script to test
  # trim the '/tests' prefix from the filename
  # shellcheck disable=SC2154
  REMOVE_TESTS_PREFIX="${BATS_TEST_FILENAME//\/tests/}"
  # replace '.bats' with '.sh'
  REPLACE_EXTENSION="${REMOVE_TESTS_PREFIX//.bats/.sh}"
  if [[ -f "${REPLACE_EXTENSION}" ]]; then
    source "${REPLACE_EXTENSION}"
  else
    echo "Error: File '${REPLACE_EXTENSION}' not found. Aborting." >&2
    exit 1
  fi

  # Setup test environment variables
  export TEST_VAR="test_value"
  export ANOTHER_VAR="another_value"

  # Setup test environment by creating dummy binaries
  TEST_BIN_DIR=$(mktemp -d)
  export TEST_BIN_DIR
  export PATH="${TEST_BIN_DIR}:${PATH}"

  # Create a dummy executable
  touch "${TEST_BIN_DIR}/existing-command"
  chmod +x "${TEST_BIN_DIR}/existing-command"
}

# Clean up after tests
teardown() {
  # Clean up test directory
  rm -rf "${TEST_BIN_DIR}" 2>/dev/null || true
  unset TEST_BIN_DIR

  # Unset test environment variables
  unset TEST_VAR ANOTHER_VAR EMPTY_VAR SPACE_VAR SPECIAL_VAR
}

# ============================================================================
# validations::check_required_vars()
# ============================================================================

# bats test_tags=unit_test
@test "validations::check_required_vars() works: All variables are set" {
  run validations::check_required_vars "TEST_VAR" "ANOTHER_VAR"

  assert_success
  assert_output ""
}

# bats test_tags=unit_test
@test "validations::check_required_vars() errors: One variable is empty" {
  export EMPTY_VAR=""

  run validations::check_required_vars "TEST_VAR" "EMPTY_VAR"

  assert_failure
  assert_output --partial "Error: EMPTY_VAR environment variable is required"
}

# bats test_tags=unit_test
@test "validations::check_required_vars() errors: One variable is unset" {
  run validations::check_required_vars "TEST_VAR" "UNSET_VAR"

  assert_failure
  assert_output --partial "Error: UNSET_VAR environment variable is required"
}

# bats test_tags=unit_test
@test "validations::check_required_vars() errors: No arguments provided" {
  run validations::check_required_vars

  assert_failure
  assert_output --partial "Error: validations::check_required_vars() requires at least one variable name"
}

# bats test_tags=unit_test
@test "validations::check_required_vars() errors: Shows consolidated error for multiple missing variables" {
  run validations::check_required_vars "UNSET_VAR1" "UNSET_VAR2" "UNSET_VAR3"

  assert_failure
  assert_output --partial "Error: Missing required environment variables: UNSET_VAR1 UNSET_VAR2 UNSET_VAR3"
}

# bats test_tags=unit_test
@test "validations::check_required_vars() works: Handles variable with spaces in value" {
  export SPACE_VAR="value with spaces"

  run validations::check_required_vars "SPACE_VAR"

  assert_success
  assert_output ""
}

# bats test_tags=unit_test
@test "validations::check_required_vars() works: Handles variable with special characters" {
  export SPECIAL_VAR="!@#$%^&*()"

  run validations::check_required_vars "SPECIAL_VAR"

  assert_success
  assert_output ""
}

# ============================================================================
# validations::check_required_bins()
# ============================================================================

# bats test_tags=unit_test
@test "validations::check_required_bins() works: All binaries are in PATH" {
  run validations::check_required_bins "existing-command"

  assert_success
  assert_output ""
}

# bats test_tags=unit_test
@test "validations::check_required_bins() errors: One binary is missing" {
  run validations::check_required_bins "existing-command" "missing-command"

  assert_failure
  assert_output --partial "Error: missing-command binary is required but not found in PATH"
}

# bats test_tags=unit_test
@test "validations::check_required_bins() errors: No arguments provided" {
  run validations::check_required_bins

  assert_failure
  assert_output --partial "Error: validations::check_required_bins() requires at least one binary name"
}

# bats test_tags=unit_test
@test "validations::check_required_bins() errors: Shows consolidated error for multiple missing binaries" {
  run validations::check_required_bins "missing1" "missing2" "missing3"

  assert_failure
  assert_output --partial "Error: Missing required binaries: missing1 missing2 missing3"
}

# bats test_tags=unit_test
@test "validations::check_required_bins() works: Handles binary with special name" {
  local special_bin="${TEST_BIN_DIR}/special-bin-name!"
  touch "${special_bin}"
  chmod +x "${special_bin}"

  run validations::check_required_bins "special-bin-name!"

  assert_success
  assert_output ""
}

# bats test_tags=unit_test
@test "validations::check_required_bins() works: Handles multiple existing binaries" {
  local bin1="${TEST_BIN_DIR}/bin1"
  local bin2="${TEST_BIN_DIR}/bin2"
  local bin3="${TEST_BIN_DIR}/bin3"

  touch "${bin1}" "${bin2}" "${bin3}"
  chmod +x "${bin1}" "${bin2}" "${bin3}"

  run validations::check_required_bins "bin1" "bin2" "bin3"

  assert_success
  assert_output ""
}

# bats test_tags=unit_test
@test "validations::check_required_bins() errors: Mix of existing and missing binaries" {
  local bin1="${TEST_BIN_DIR}/existing1"
  touch "${bin1}"
  chmod +x "${bin1}"

  run validations::check_required_bins "existing1" "missing1" "missing2"

  assert_failure
  assert_output --partial "Error: missing1 binary is required but not found in PATH"
  assert_output --partial "Error: missing2 binary is required but not found in PATH"
  assert_output --partial "Error: Missing required binaries: missing1 missing2"
}

# ============================================================================
# validations::check_required_files()
# ============================================================================

# bats test_tags=unit_test
@test "validations::check_required_files() works: All files exist and are readable" {
  # Create test files
  local test_file1="${BATS_TMPDIR}/test-file1.txt"
  local test_file2="${BATS_TMPDIR}/test-file2.txt"

  touch "${test_file1}" "${test_file2}"
  chmod +r "${test_file1}" "${test_file2}"

  run validations::check_required_files "${test_file1}" "${test_file2}"

  assert_success
  assert_output ""
}

# bats test_tags=unit_test
@test "validations::check_required_files() errors: One file is missing" {
  # Create one test file
  local test_file="${BATS_TMPDIR}/test-file.txt"
  local missing_file="${BATS_TMPDIR}/missing-file.txt"

  touch "${test_file}"
  chmod +r "${test_file}"

  run validations::check_required_files "${test_file}" "${missing_file}"

  assert_failure
  assert_output --partial "Error: Required file not found: ${missing_file}"
}

# bats test_tags=unit_test
@test "validations::check_required_files() errors: No arguments provided" {
  run validations::check_required_files

  assert_failure
  assert_output --partial "Error: validations::check_required_files() requires at least one file path"
}

# bats test_tags=unit_test
@test "validations::check_required_files() errors: File exists but is not readable" {
  # Create test file (readable but will be forced "unreadable" with env var)
  local test_file="${BATS_TMPDIR}/unreadable-file.txt"

  touch "${test_file}"

  declare -r uid="$(id -u)"

  if [[ "${uid}" -eq 0 ]]; then
    # For root users: simulate unreadable file with environment variable
    export TEST_UNREADABLE_FILE="${test_file}"
  else
    # For non-root user: actually make it unreadable
    chmod a-r "${test_file}"
  fi

  run validations::check_required_files "${test_file}"

  # Clean up our test environment variable if we set it
  if [[ "${uid}" -eq 0 ]]; then
    unset TEST_UNREADABLE_FILE
  fi

  assert_failure
  assert_output --partial "Error: Required file exists but is not readable: ${test_file}"
}

# bats test_tags=unit_test
@test "validations::check_required_files() errors: Shows consolidated error for multiple missing files" {
  local missing_file1="${BATS_TMPDIR}/missing-file1.txt"
  local missing_file2="${BATS_TMPDIR}/missing-file2.txt"
  local missing_file3="${BATS_TMPDIR}/missing-file3.txt"

  run validations::check_required_files "${missing_file1}" "${missing_file2}" "${missing_file3}"

  assert_failure
  assert_output --partial "Error: Missing required files:"
  assert_output --partial "  - ${missing_file1}"
  assert_output --partial "  - ${missing_file2}"
  assert_output --partial "  - ${missing_file3}"
}

# bats test_tags=unit_test
@test "validations::check_required_files() works: Handles file path with spaces" {
  # Create test file with space in name
  local test_file="${BATS_TMPDIR}/test file with spaces.txt"

  touch "${test_file}"
  chmod +r "${test_file}"

  run validations::check_required_files "${test_file}"

  assert_success
  assert_output ""
}

# bats test_tags=unit_test
@test "validations::check_required_files() works: Handles file path with special characters" {
  # Create test file with special chars in name
  local test_file="${BATS_TMPDIR}/test-file-special!@#.txt"

  touch "${test_file}"
  chmod +r "${test_file}"

  run validations::check_required_files "${test_file}"

  assert_success
  assert_output ""
}

# bats test_tags=unit_test
@test "validations::check_required_files() errors: Mix of existing and missing files" {
  # Create one test file
  local test_file="${BATS_TMPDIR}/existing-file.txt"
  local missing_file1="${BATS_TMPDIR}/missing-file1.txt"
  local missing_file2="${BATS_TMPDIR}/missing-file2.txt"

  touch "${test_file}"
  chmod +r "${test_file}"

  run validations::check_required_files "${test_file}" "${missing_file1}" "${missing_file2}"

  assert_failure
  assert_output --partial "Error: Required file not found: ${missing_file1}"
  assert_output --partial "Error: Required file not found: ${missing_file2}"
  assert_output --partial "Error: Missing required files:"
}

# ============================================================================
# Integration tests
# ============================================================================

# bats test_tags=integration_test
@test "validations.sh works: Can be sourced without errors" {
  run source "${REPLACE_EXTENSION}"

  assert_success
}

# Contains AI-generated edits. Instructions: .github/instructions/bats.instructions.md
