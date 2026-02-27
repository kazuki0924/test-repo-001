#!/usr/bin/env bats
# shellcheck disable=SC2030,SC2031,SC2154
# bats file_tags=shared

# Load BATS libraries
bats_load_library bats-support/load.bash
bats_load_library bats-assert/load.bash
bats_load_library bats-mock/stub.bash

setup() {
  BATS_TMPDIR="$(mktemp -d)"
  export BATS_TMPDIR
  export SKIP_LOG=1

  # Source the script under test
  # Trim '/tests' from test filename
  REMOVE_TESTS_PREFIX="${BATS_TEST_FILENAME//\/tests/}"
  # Replace extension to .sh
  REPLACE_EXTENSION="${REMOVE_TESTS_PREFIX//.bats/.sh}"
  if [[ -f "${REPLACE_EXTENSION}" ]]; then
    source "${REPLACE_EXTENSION}"
  else
    echo "Error: File '${REPLACE_EXTENSION}' not found. Aborting." >&2
    exit 1
  fi

  # Setup test environments
  export PROJECT_ROOT="${BATS_TMPDIR}"
}

teardown() {
  rm -rf "${BATS_TMPDIR}"
  unset PROJECT_ROOT
}

# ============================================================================
# dotenv::dotenv_set_or_replace_variables()
# ============================================================================

# bats test_tags=unit_test
@test "dotenv::dotenv_set_or_replace_variables works: creates .env and adds variable" {
  run dotenv::dotenv_set_or_replace_variables "FOO=bar"
  assert_success
  run grep -E '^export FOO="bar"$' "${PROJECT_ROOT}/.env"
  assert_success
}

# bats test_tags=unit_test
@test "dotenv::dotenv_set_or_replace_variables works: replaces existing variable" {
  # Pre-create .env with FOO=old in PROJECT_ROOT
  printf 'export FOO="old"\n' > "${PROJECT_ROOT}/.env"

  run dotenv::dotenv_set_or_replace_variables "FOO=new"
  assert_success
  # Existing entry should be replaced with export syntax
  run grep -E '^export FOO="new"$' "${PROJECT_ROOT}/.env"
  assert_success
}

# bats test_tags=unit_test
@test "dotenv::dotenv_set_or_replace_variables works: updates and appends multiple variables" {
  # Pre-create .env with one variable in PROJECT_ROOT
  printf 'export FOO="one"\n' > "${PROJECT_ROOT}/.env"

  run dotenv::dotenv_set_or_replace_variables "FOO=two" "BAZ=qux"
  assert_success
  run grep -E '^export FOO="two"$' "${PROJECT_ROOT}/.env"
  assert_success
  run grep -E '^export BAZ="qux"$' "${PROJECT_ROOT}/.env"
  assert_success
}

# bats test_tags=unit_test
@test "dotenv::dotenv_set_or_replace_variables errors: no arguments provided" {
  run dotenv::dotenv_set_or_replace_variables
  assert_failure
  assert_output --partial "dotenv::dotenv_set_or_replace_variables requires at least one KEY=VALUE argument"
}

# Contains AI-generated edits. Instructions: .github/instructions/bats.instructions.md
