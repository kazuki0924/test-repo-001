#!/usr/bin/env bats
# shellcheck disable=SC2030,SC2031

# bats file_tags=devcontainers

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
}

# Clean up after tests
teardown() {
  # Unstub all stubbed commands
  unstub yq 2>/dev/null || true

  rm -rf "${BATS_TMPDIR}"
}

# ============================================================================
# update_compose_tool_versions()
# ============================================================================

# bats test_tags=unit_test
@test "update_compose_tool_versions() works: Updates compose.yml with tool versions" {
  # Create a temporary .env.tool-versions file
  mkdir -p "${BATS_TMPDIR}/.devcontainer/common"
  printf 'export NODE_VERSION="22.6.0"\nexport PYTHON_VERSION="3.12.0"\n' > "${BATS_TMPDIR}/.env.tool-versions"
  touch "${BATS_TMPDIR}/.devcontainer/common/compose.yml"

  cd "${BATS_TMPDIR}" || exit 1

  stub yq \
    "-i * ./.devcontainer/common/compose.yml : echo 'Updated compose.yml'"

  run update_compose_tool_versions

  assert_success
}

# bats test_tags=unit_test
@test "update_compose_tool_versions() errors: yq command fails" {
  # Create a temporary .env.tool-versions file
  mkdir -p "${BATS_TMPDIR}/.devcontainer/common"
  printf 'export NODE_VERSION="22.6.0"\n' > "${BATS_TMPDIR}/.env.tool-versions"
  touch "${BATS_TMPDIR}/.devcontainer/common/compose.yml"

  cd "${BATS_TMPDIR}" || exit 1

  stub yq \
    "-i * ./.devcontainer/common/compose.yml : exit 1"

  run update_compose_tool_versions

  assert_failure 2
}

# ============================================================================
# main()
# ============================================================================

# bats test_tags=integration_test
@test "main() works: Completes successfully" {
  # Create a temporary .env.tool-versions file and compose.yml
  mkdir -p "${BATS_TMPDIR}/.devcontainer/common"
  printf 'export NODE_VERSION="22.6.0"\n' > "${BATS_TMPDIR}/.env.tool-versions"
  touch "${BATS_TMPDIR}/.devcontainer/common/compose.yml"

  cd "${BATS_TMPDIR}" || exit 1

  stub yq \
    "-i * ./.devcontainer/common/compose.yml : echo 'Updated compose.yml'"

  run main

  assert_success
}

# bats test_tags=integration_test
@test "main() errors: Missing required binaries" {
  validations::check_required_bins() {
    echo "Error: 'yq' command not found"
    return 1
  }

  run main

  assert_failure
  assert_output --partial "Error: 'yq' command not found"
}

# bats test_tags=integration_test
@test "main() errors: Missing required files" {
  cd "${BATS_TMPDIR}" || exit 1

  # Override check_required_bins to pass
  validations::check_required_bins() {
    return 0
  }

  run main

  assert_failure
}
