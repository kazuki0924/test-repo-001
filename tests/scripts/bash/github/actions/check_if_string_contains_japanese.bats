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

  # Create a temporary file to simulate GITHUB_OUTPUT
  GITHUB_OUTPUT="$(mktemp)"
  export GITHUB_OUTPUT

  # source the script to test
  # trim the "/tests" prefix from the filename
  # shellcheck disable=SC2154
  REMOVE_TESTS_PREFIX="${BATS_TEST_FILENAME//\/tests/}"
  # replace ".bats" with ".sh"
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
  # Remove the temporary GITHUB_OUTPUT file
  rm -f "${GITHUB_OUTPUT}" 2>/dev/null || true

  # Unset test environment variables
  unset GITHUB_OUTPUT SCRIPT
}

# ============================================================================
# check_if_string_contains_japanese.sh
# ============================================================================

# bats test_tags=unit_test
@test "check_if_string_contains_japanese.sh errors: no argument provided" {
  run bash "${SCRIPT}"

  assert_failure
  assert_output --partial "Error: Missing required string argument(s)"
  assert_output --partial "Usage: ${SCRIPT} <string1> [string2 ...]"
}

# bats test_tags=unit_test
@test "check_if_string_contains_japanese.sh works: detects hiragana characters in single argument" {
  run bash "${SCRIPT}" "こんにちは"

  assert_success
  assert_output --partial "One or more provided strings contain Japanese characters."
  run cat "${GITHUB_OUTPUT}"
  assert_line "string_contains_japanese=true"
}

# bats test_tags=unit_test
@test "check_if_string_contains_japanese.sh works: detects katakana characters in single argument" {
  run bash "${SCRIPT}" "テスト"

  assert_success
  assert_output --partial "One or more provided strings contain Japanese characters."
  run cat "${GITHUB_OUTPUT}"
  assert_line "string_contains_japanese=true"
}

# bats test_tags=unit_test
@test "check_if_string_contains_japanese.sh works: detects kanji characters in single argument" {
  run bash "${SCRIPT}" "日本語"

  assert_success
  assert_output --partial "One or more provided strings contain Japanese characters."
  run cat "${GITHUB_OUTPUT}"
  assert_line "string_contains_japanese=true"
}

# bats test_tags=unit_test
@test "check_if_string_contains_japanese.sh works: detects mixed Japanese and Latin characters in single argument" {
  run bash "${SCRIPT}" "Test 日本語 Title"

  assert_success
  assert_output --partial "One or more provided strings contain Japanese characters."
  run cat "${GITHUB_OUTPUT}"
  assert_line "string_contains_japanese=true"
}

# bats test_tags=unit_test
@test "check_if_string_contains_japanese.sh works: rejects Latin-only text in single argument" {
  run bash "${SCRIPT}" "English title only"

  assert_success
  assert_output --partial "None of the provided strings contain Japanese characters."
  run cat "${GITHUB_OUTPUT}"
  assert_line "string_contains_japanese=false"
}

# bats test_tags=unit_test
@test "check_if_string_contains_japanese.sh works: rejects special characters in single argument" {
  run bash "${SCRIPT}" "Special chars: !@#$%^&*()_+"

  assert_success
  assert_output --partial "None of the provided strings contain Japanese characters."
  run cat "${GITHUB_OUTPUT}"
  assert_line "string_contains_japanese=false"
}

# bats test_tags=unit_test
@test "check_if_string_contains_japanese.sh works: rejects empty string in single argument" {
  run bash "${SCRIPT}" ""

  assert_success
  assert_output --partial "None of the provided strings contain Japanese characters."
  run cat "${GITHUB_OUTPUT}"
  assert_line "string_contains_japanese=false"
}

# bats test_tags=unit_test
@test "check_if_string_contains_japanese.sh works: detects Japanese in one of multiple arguments" {
  run bash "${SCRIPT}" "English" "こんにちは" "Another English"

  assert_success
  assert_output --partial "One or more provided strings contain Japanese characters."
  run cat "${GITHUB_OUTPUT}"
  assert_line "string_contains_japanese=true"
}

# bats test_tags=unit_test
@test "check_if_string_contains_japanese.sh works: rejects Latin-only text in multiple arguments" {
  run bash "${SCRIPT}" "English" "Another English" "Yet Another English"

  assert_success
  assert_output --partial "None of the provided strings contain Japanese characters."
  run cat "${GITHUB_OUTPUT}"
  assert_line "string_contains_japanese=false"
}

# bats test_tags=unit_test
@test "check_if_string_contains_japanese.sh works: detects Japanese in first of multiple arguments" {
  run bash "${SCRIPT}" "こんにちは" "English" "Another English"

  assert_success
  assert_output --partial "One or more provided strings contain Japanese characters."
  run cat "${GITHUB_OUTPUT}"
  assert_line "string_contains_japanese=true"
}

# bats test_tags=unit_test
@test "check_if_string_contains_japanese.sh works: test" {
  run bash "${SCRIPT}" github: instructionsを改めて最適化する

  assert_success
  assert_output --partial "One or more provided strings contain Japanese characters."
  run cat "${GITHUB_OUTPUT}"
  assert_line "string_contains_japanese=true"
}

# Contains AI-generated edits.
