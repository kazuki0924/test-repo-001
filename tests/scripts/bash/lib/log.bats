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
}

# Clean up after tests
teardown() {
  : # No teardown needed
}

# ============================================================================
# log::marker()
# ============================================================================

# bats test_tags=unit_test
@test "log::marker() works: Returns empty string" {
  run log::marker

  assert_success
  assert_output ""
}

# ============================================================================
# log::color_echo()
# ============================================================================

# bats test_tags=unit_test
@test "log::color_echo() works: Wraps text with color codes" {
  run log::color_echo "${RED:?}" "This is red text"

  assert_success
  assert_output $'\e[31mThis is red text\e[0m'
}

# bats test_tags=unit_test
@test "log::color_echo() works: Handles empty text" {
  run log::color_echo "${BLUE:?}" ""

  assert_success
  assert_output $'\e[34m\e[0m'
}

# bats test_tags=unit_test
@test "log::color_echo() works: Handles text with special characters" {
  run log::color_echo "${GREEN:?}" "Special: !@#$%^&*()"

  assert_success
  assert_output $'\e[32mSpecial: !@#$%^&*()\e[0m'
}

# bats test_tags=unit_test
@test "log::color_echo() works: Handles multiline text" {
  run log::color_echo "${BLUE:?}" "Line 1\nLine 2\nLine 3"

  assert_success
  assert_output $'\e[34mLine 1\nLine 2\nLine 3\e[0m'
}

# ============================================================================
# log::info()
# ============================================================================

# bats test_tags=unit_test
@test "log::info() works: Outputs green text to stdout" {
  run log::info "Info message"

  assert_success
  assert_output $'\e[32mInfo message\e[0m'
}

# bats test_tags=unit_test
@test "log::info() works: Handles multiline message" {
  run log::info "Line 1\nLine 2\nLine 3"

  assert_success
  assert_output $'\e[32mLine 1\nLine 2\nLine 3\e[0m'
}

# ============================================================================
# log::warn()
# ============================================================================

# bats test_tags=unit_test
@test "log::warn() works: Outputs yellow text to stderr" {
  run log::warn "Warning message"

  assert_success
  assert_output $'\e[33mWarning: Warning message\e[0m'
}

# bats test_tags=unit_test
@test "log::warn() works: Handles special characters in message" {
  run log::warn "Watch out! Symbols: !@#$%^&*()"

  assert_success
  assert_output $'\e[33mWarning: Watch out! Symbols: !@#$%^&*()\e[0m'
}

# ============================================================================
# log::error()
# ============================================================================

# bats test_tags=unit_test
@test "log::error() works: Outputs red text to stderr" {
  run log::error "Error message"

  assert_success
  assert_output $'\e[31mError: Error message\e[0m'
}

# bats test_tags=unit_test
@test "log::error() works: Handles multiline error message" {
  run log::error "Error line 1\nError line 2"

  assert_success
  assert_output $'\e[31mError: Error line 1\nError line 2\e[0m'
}

# ============================================================================
# log::debug()
# ============================================================================

# bats test_tags=unit_test
@test "log::debug() works: Outputs blue text to stderr" {
  run log::debug "Debug message"

  assert_success
  assert_output $'\e[34mDebug message\e[0m'
}

# bats test_tags=unit_test
@test "log::debug() works: Handles empty message" {
  run log::debug ""

  assert_success
  assert_output $'\e[34m\e[0m'
}

# ============================================================================
# log::debug::beautify_json()
# ============================================================================

# bats test_tags=unit_test
@test "log::debug::beautify_json() works: Formats JSON correctly" {
  run log::debug::beautify_json '{"key":"value"}'

  assert_success
  assert_output --partial '"key": "value"'
}

# bats test_tags=unit_test
@test "log::debug::beautify_json() errors: Handles jq failure" {
  run log::debug::beautify_json "invalid json"

  assert_failure
  assert_output --partial $'\e[31mError: Failed to beautify input:\e[0m'
  assert_output --partial "invalid json"
}

# bats test_tags=unit_test
@test "log::debug::beautify_json() works: Handles complex JSON" {
  local complex_json='{"array":[1,2,3],"nested":{"key":"value"},"boolean":true,"null":null}'

  run log::debug::beautify_json "${complex_json}"

  assert_success
  assert_output --partial '"array": ['
  assert_output --partial '"nested": {'
  assert_output --partial '"boolean": true'
  assert_output --partial '"null": null'
}

# ============================================================================
# log::trap_err()
# ============================================================================

# bats test_tags=unit_test
@test "log::trap_err works: Reports error context" {
  # Create a wrapper function to get around the bash special variable issues
  function test_log_trap_err() {
    local file="test_file.sh"
    local line="42"
    local command="test command"
    local status="7"
    log::trap_err "${file}" "${line}" "${command}" "${status}"
  }

  run test_log_trap_err

  assert_success
  assert_output --partial $'\e[34mStack Trace: An error occurred in test_file.sh(42) executing: test command (status: 7)\e[0m'
}

# bats test_tags=unit_test
@test "log::trap_err works: Direct call" {
  run log::trap_err "test_file.sh" "123" "failed_command args"

  assert_success
  assert_output --partial "An error occurred in test_file.sh(123) executing: failed_command args"
}

# ============================================================================
# Integration tests
# ============================================================================

# bats test_tags=integration_test
@test "log.sh works: Can be sourced without errors" {
  run source "${REPLACE_EXTENSION}"

  assert_success
}

# bats test_tags=integration_test
@test "log.sh works: Error trap is properly set when sourcing the script" {
  # Source the file directly
  source "${REPLACE_EXTENSION}"

  # Check if the ERR trap is set
  local trap_content
  trap_content=$(trap -p ERR)

  # The trap should contain our log::trap_err function
  [[ "${trap_content}" =~ "log::trap_err" ]] || return 1
}

# bats test_tags=integration_test
@test "log.sh works: Can be sourced multiple times (short-circuit)" {

  run source "${REPLACE_EXTENSION}" && source "${REPLACE_EXTENSION}"

  assert_success
}
