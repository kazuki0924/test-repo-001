#!/usr/bin/env bats
# shellcheck disable=SC2030,SC2031

# bats file_tags=utils

# Load bats libraries
bats_load_library bats-support/load.bash
bats_load_library bats-assert/load.bash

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
    export SCRIPT="${REPLACE_EXTENSION}"
  else
    echo "Error: File '${REPLACE_EXTENSION}' not found. Aborting." >&2
    exit 1
  fi
}

# Clean up after tests
teardown() {
  rm -rf "${BATS_TMPDIR}"
  unset BASE_DATE SCRIPT
}

# ============================================================================
# get_2_week_later_YYYY-MM-DD.sh
# ============================================================================

# bats test_tags=unit_test
@test "get_2_week_later_YYYY-MM-DD.sh works: Calculates 2 weeks later from today" {
  unset BASE_DATE

  run "${SCRIPT}"

  assert_success
  # Output should be a valid YYYY-MM-DD date
  assert_output --regexp '^[0-9]{4}-[0-9]{2}-[0-9]{2}$'
}

# bats test_tags=unit_test
@test "get_2_week_later_YYYY-MM-DD.sh works: Calculates 2 weeks later from BASE_DATE" {
  export BASE_DATE="2025-01-01"

  run "${SCRIPT}"

  assert_success
  assert_output "2025-01-15"
}

# bats test_tags=unit_test
@test "get_2_week_later_YYYY-MM-DD.sh works: Handles month boundary" {
  export BASE_DATE="2025-02-20"

  run "${SCRIPT}"

  assert_success
  assert_output "2025-03-06"
}

# bats test_tags=unit_test
@test "get_2_week_later_YYYY-MM-DD.sh works: Handles year boundary" {
  export BASE_DATE="2025-12-25"

  run "${SCRIPT}"

  assert_success
  assert_output "2026-01-08"
}

# bats test_tags=unit_test
@test "get_2_week_later_YYYY-MM-DD.sh errors: Invalid BASE_DATE format" {
  export BASE_DATE="2025/01/01"

  run "${SCRIPT}"

  assert_failure
  assert_output --partial "Error: BASE_DATE '2025/01/01' is not in YYYY-MM-DD format"
}

# bats test_tags=unit_test
@test "get_2_week_later_YYYY-MM-DD.sh errors: Invalid date value" {
  export BASE_DATE="2025-13-45"

  run "${SCRIPT}"

  assert_failure
  assert_output --partial "Error: BASE_DATE '2025-13-45' is not a valid date"
}
