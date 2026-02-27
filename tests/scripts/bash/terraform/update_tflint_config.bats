#!/usr/bin/env bats
# shellcheck disable=SC2030,SC2031

# bats file_tags=terraform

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

  # Set required environment variables for tests
  export TFLINT_VERSION="0.50.0"
  export TFLINT_RULESET_AWS_VERSION="0.30.0"
}

# Clean up after tests
teardown() {
  # Unstub all stubbed commands
  unstub hcledit 2>/dev/null || true

  # Unset test environment variables
  unset TFLINT_VERSION TFLINT_RULESET_AWS_VERSION
}

# ============================================================================
# update_tflint_config()
# ============================================================================

# bats test_tags=unit_test
@test "update_tflint_config() works: Updates both tflint and AWS ruleset versions" {
  stub hcledit \
    "update * : echo 'Updated tflint version'" \
    "update * : echo 'Updated AWS version'"

  run update_tflint_config

  assert_success
}

# bats test_tags=unit_test
@test "update_tflint_config() errors: hcledit fails to update tflint version" {
  stub hcledit \
    "update * : exit 1"

  run update_tflint_config

  assert_failure 2
}

# bats test_tags=unit_test
@test "update_tflint_config() errors: hcledit fails to update AWS ruleset version" {
  stub hcledit \
    "update * : echo 'Updated tflint version'" \
    "update * : exit 1"

  run update_tflint_config

  assert_failure 2
}

# ============================================================================
# main()
# ============================================================================

# bats test_tags=integration_test
@test "main() works: Completes successfully" {
  stub hcledit \
    "update * : echo 'Updated tflint version'" \
    "update * : echo 'Updated AWS version'"

  # Create temporary test files
  cd "${BATS_TMPDIR}" || exit 1
  echo 'export TFLINT_VERSION="0.50.0"' > .env.tool-versions
  echo 'export TFLINT_RULESET_AWS_VERSION="0.30.0"' >> .env.tool-versions
  touch .tflint.hcl

  run main

  assert_success
}

# bats test_tags=integration_test
@test "main() errors: Missing required binaries" {
  # Mock the validations::check_required_bins function to fail
  validations::check_required_bins() {
    echo "Error: 'hcledit' command not found"
    return 1
  }

  run main

  assert_failure
  assert_output --partial "Error: 'hcledit' command not found"
}

# bats test_tags=integration_test
@test "main() errors: Missing required files" {
  # Create a temp dir without the needed files
  cd "${BATS_TMPDIR}" || exit 1

  # Override check_required_bins to pass
  validations::check_required_bins() {
    return 0
  }

  run main

  assert_failure
}
