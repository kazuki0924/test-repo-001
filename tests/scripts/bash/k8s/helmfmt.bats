#!/usr/bin/env bats
# shellcheck disable=SC2030,SC2031

# bats file_tags=k8s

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

  export TEST_TMP_DIR="${BATS_TEST_DIRNAME:?}/tmp"
  mkdir -p "${TEST_TMP_DIR}"
  export TEST_FILE="${TEST_TMP_DIR}/test.yml"
  cd "${TEST_TMP_DIR}" || exit 1
}

# Clean up after tests
teardown() {
  rm -rf "${BATS_TMPDIR}"
  rm -rf "${TEST_TMP_DIR}"
}

# ============================================================================
# main() integration test
# ============================================================================

# bats test_tags=integration_test
@test "main() works: Formats helm deployment file successfully" {
  local unformatted_fixture="${BATS_TEST_DIRNAME:?}/fixtures/helm/unformatted/deployment.yml"
  local formatted_fixture="${BATS_TEST_DIRNAME:?}/fixtures/helm/formatted/deployment.yml"

  cp "${unformatted_fixture}" "${TEST_FILE}"

  run main "${TEST_FILE}"

  assert_success

  run diff "${TEST_FILE}" "${formatted_fixture}"

  assert_success
}
