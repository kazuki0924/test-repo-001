#!/usr/bin/env bats
# shellcheck disable=SC2030,SC2031

# bats file_tags=workflows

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
  export GH_ORG="my-org"
  export ISSUE_TYPE_NAME="Hoge"
  export ISSUE_TYPE_DESCRIPTION="for testing"
  export ISSUE_TYPE_COLOR="ORANGE"
  export ISSUE_TYPE_ID="IT_kwDOBNoyCc4BlmSm"
  export GH_TOKEN="dummy-token"
}

# Clean up after tests
teardown() {
  # Unstub all stubbed commands
  unstub gh 2>/dev/null || true
  unstub jq 2>/dev/null || true

  # Unset test environment variables
  unset GH_ORG ISSUE_TYPE_NAME ISSUE_TYPE_DESCRIPTION ISSUE_TYPE_COLOR ISSUE_TYPE_ID GH_TOKEN
}

# ============================================================================
# usage()
# ============================================================================

# bats test_tags=unit_test
@test "usage() works: Displays help message" {
  run usage

  assert_success
  assert_output --partial "Usage:"
  assert_output --partial "Commands:"
  assert_output --partial "Options:"
  assert_output --partial "Environment variables required:"
}

# ============================================================================
# parse_args()
# ============================================================================

# bats test_tags=unit_test
@test "parse_args() works: Returns create command" {
  run parse_args create

  assert_success
  assert_output "create"
}

# bats test_tags=unit_test
@test "parse_args() works: Returns update command" {
  run parse_args update

  assert_success
  assert_output "update"
}

# bats test_tags=unit_test
@test "parse_args() works: Returns delete command" {
  run parse_args delete

  assert_success
  assert_output "delete"
}

# bats test_tags=unit_test
@test "parse_args() works: Sets environment variables from short options" {
  unset GH_ORG ISSUE_TYPE_NAME ISSUE_TYPE_DESCRIPTION ISSUE_TYPE_COLOR

  parse_args create -o test-org -n "TestType" -d "Test Description" -c "BLUE"

  assert [ "${GH_ORG}" = "test-org" ]
  assert [ "${ISSUE_TYPE_NAME}" = "TestType" ]
  assert [ "${ISSUE_TYPE_DESCRIPTION}" = "Test Description" ]
  assert [ "${ISSUE_TYPE_COLOR}" = "BLUE" ]
}

# bats test_tags=unit_test
@test "parse_args() works: Sets environment variables from long options" {
  unset GH_ORG ISSUE_TYPE_NAME ISSUE_TYPE_DESCRIPTION ISSUE_TYPE_COLOR

  parse_args create --org test-org --name "TestType" --description "Test Description" --color "BLUE"

  assert [ "${GH_ORG}" = "test-org" ]
  assert [ "${ISSUE_TYPE_NAME}" = "TestType" ]
  assert [ "${ISSUE_TYPE_DESCRIPTION}" = "Test Description" ]
  assert [ "${ISSUE_TYPE_COLOR}" = "BLUE" ]
}

# bats test_tags=unit_test
@test "parse_args() errors: Unknown command" {
  run parse_args invalid-command

  assert_failure
  assert_output --partial "Error: Unknown command 'invalid-command'"
}

# bats test_tags=unit_test
@test "parse_args() errors: Unknown option" {
  run parse_args create --invalid-option value

  assert_failure
  assert_output --partial "Error: Unknown option '--invalid-option'"
}

# bats test_tags=unit_test
@test "parse_args() works: help command" {
  run parse_args help

  assert_success
  assert_output --partial "Usage:"
}

# bats test_tags=unit_test
@test "parse_args() works: -h option" {
  run parse_args -h

  assert_success
  assert_output --partial "Usage:"
}

# bats test_tags=unit_test
@test "parse_args() works: --help option during command" {
  run parse_args create --help

  assert_success
  assert_output --partial "Usage:"
}

# ============================================================================
# check_issue_type_exists()
# ============================================================================

# bats test_tags=unit_test
@test "check_issue_type_exists() works: Returns Issue Type ID" {
  # Mock valid gh api graphql response
  get_issue_type_response="${BATS_TEST_DIRNAME:?}/fixtures/issue_type/get_issue_type_response.json"

  stub gh \
    "api graphql * : cat ${get_issue_type_response}"

  result="$(check_issue_type_exists "my-org" "Bug")"
  assert [ "${result}" = "IT_kwDOBNoyCc4A3P6x" ]
}

# bats test_tags=unit_test
@test "check_issue_type_exists() works: Returns nothing when Issue Type not found" {
  # Mock valid gh api graphql response
  get_issue_type_response="${BATS_TEST_DIRNAME:?}/fixtures/issue_type/get_issue_type_empty_response.json"

  stub gh \
    "api graphql * : cat ${get_issue_type_response}"

  result="$(check_issue_type_exists "my-org" "NonExistent")"
  assert [ -z "${result}" ]
}

# bats test_tags=unit_test
@test "check_issue_type_exists() errors: gh api graphql fails" {
  # Mock invalid gh api graphql response
  error_response="${BATS_TEST_DIRNAME:?}/fixtures/error/bad_credentials.json"

  stub gh \
    "api graphql * : cat ${error_response} >&2 && exit 1"

  run check_issue_type_exists "my-org" "Bug"

  assert_failure
  assert_output --partial "Error: issue_type/get_issue_type.graphql API Request failed"
}

# bats test_tags=unit_test
@test "check_issue_type_exists() errors: jq fails to parse API response" {
  # Mock valid gh api graphql response
  get_issue_type_response="${BATS_TEST_DIRNAME:?}/fixtures/issue_type/get_issue_type_response.json"

  stub gh \
    "api graphql * : cat ${get_issue_type_response}"

  # Mock failing jq command
  stub jq \
    "-r * : exit 1"

  run check_issue_type_exists "my-org" "Bug"

  assert_failure
  assert_output --partial "Error: Failed to parse issue_type/get_issue_type.graphql API Response with jq"
}

# bats test_tags=unit_test
@test "check_issue_type_exists() errors: jq fails to extract Issue ID" {
  # Mock valid gh api graphql response
  get_issue_type_response="${BATS_TEST_DIRNAME:?}/fixtures/issue_type/get_issue_type_response.json"

  stub gh \
    "api graphql * : cat ${get_issue_type_response}"

  # Mock failing jq command
  extracted_issue_type="${BATS_TEST_DIRNAME:?}/fixtures/issue_type/extracted_issue_type.json"

  stub jq \
    "-r * : cat ${extracted_issue_type}" \
    "-r .id : exit 1"

  run check_issue_type_exists "my-org" "Bug"

  assert_failure
  assert_output --partial "Error: Failed to extract Issue ID from issue_type/get_issue_type.graphql API Response with jq"
}

# ============================================================================
# create_issue_type()
# ============================================================================

# bats test_tags=unit_test
@test "create_issue_type() works: Creates a new Issue Type" {
  # Mock valid gh api graphql response
  create_issue_type_response="${BATS_TEST_DIRNAME:?}/fixtures/issue_type/create_issue_type_response.json"

  stub gh \
    "api * : echo 'O_kgDOBNoyCQ'" \
    "api graphql * : cat ${create_issue_type_response}"

  run create_issue_type "my-org" "Hoge" "for testing" "ORANGE"

  assert_success
}

# bats test_tags=unit_test
@test "create_issue_type() errors: gh api fails" {
  # Mock invalid gh api response
  stub gh \
    "api * : exit 1"

  run create_issue_type "my-org" "Hoge" "for testing" "ORANGE"

  assert_failure
  assert_output --partial "Error: gh api orgs/my-org Request failed"
}

# bats test_tags=unit_test
@test "create_issue_type() errors: gh api graphql fails" {
  # Mock invalid gh api graphql response
  error_response="${BATS_TEST_DIRNAME:?}/fixtures/error/bad_credentials.json"

  stub gh \
    "api * : echo 'O_kgDOBNoyCQ'" \
    "api graphql * : cat ${error_response} >&2 && exit 1"

  run create_issue_type "my-org" "Hoge" "for testing" "ORANGE"

  assert_failure
  assert_output --partial "Error: issue_type/create_issue_type.graphql API Request failed"
}

# ============================================================================
# update_issue_type()
# ============================================================================

# bats test_tags=unit_test
@test "update_issue_type() works: Updates an existing Issue Type" {
  # Mock valid gh api graphql response
  update_issue_type_response="${BATS_TEST_DIRNAME:?}/fixtures/issue_type/update_issue_type_response.json"

  stub gh \
    "api graphql * : cat ${update_issue_type_response}"

  run update_issue_type "IT_kwDOBNoyCc4BlmSm" "updated description" "RED" "Hoge"

  assert_success
}

# bats test_tags=unit_test
@test "update_issue_type() errors: gh api fails" {
  # Mock invalid gh api graphql response
  error_response="${BATS_TEST_DIRNAME:?}/fixtures/error/bad_credentials.json"

  stub gh \
    "api graphql * : cat ${error_response} >&2 && exit 1"

  run update_issue_type "IT_kwDOBNoyCc4BlmSm" "updated description" "RED" "Hoge"

  assert_failure
  assert_output --partial "Error: issue_type/update_issue_type.graphql API Request failed"
}

# ============================================================================
# delete_issue_type
# ============================================================================

# bats test_tags=unit_test
@test "delete_issue_type() works: Deletes an Issue Type" {
  # Mock valid gh api graphql response
  delete_issue_type_response="${BATS_TEST_DIRNAME:?}/fixtures/issue_type/delete_issue_type_response.json"

  stub gh \
    "api graphql * : cat ${delete_issue_type_response}"

  run delete_issue_type "IT_kwDOBNoyCc4BlmSm" "Hoge"

  assert_success
}

# bats test_tags=unit_test
@test "delete_issue_type() errors: gh api fails" {
  # Mock invalid gh api graphql response
  error_response="${BATS_TEST_DIRNAME:?}/fixtures/error/bad_credentials.json"

  stub gh \
    "api graphql * : cat ${error_response} >&2 && exit 1"

  run delete_issue_type "IT_kwDOBNoyCc4BlmSm" "Hoge"

  assert_failure
  assert_output --partial "Error: issue_type/delete_issue_type.graphql API Request failed"
}

# ============================================================================
# check_required_vars_by_command()
# ============================================================================

# bats test_tags=unit_test
@test "check_required_vars_by_command() works: create command with all required vars" {
  export GH_ORG="test-org"
  export ISSUE_TYPE_NAME="TestType"
  export ISSUE_TYPE_DESCRIPTION="Test Description"
  export ISSUE_TYPE_COLOR="BLUE"
  export GH_TOKEN="dummy-token"

  run check_required_vars_by_command "create"

  assert_success
}

# bats test_tags=unit_test
@test "check_required_vars_by_command() works: update command with all required vars" {
  export GH_ORG="test-org"
  export ISSUE_TYPE_NAME="TestType"
  export ISSUE_TYPE_DESCRIPTION="Test Description"
  export ISSUE_TYPE_COLOR="BLUE"
  export GH_TOKEN="dummy-token"

  run check_required_vars_by_command "update"

  assert_success
}

# bats test_tags=unit_test
@test "check_required_vars_by_command() works: delete command with all required vars" {
  export GH_ORG="test-org"
  export ISSUE_TYPE_NAME="TestType"
  export GH_TOKEN="dummy-token"
  unset ISSUE_TYPE_DESCRIPTION ISSUE_TYPE_COLOR

  run check_required_vars_by_command "delete"

  assert_success
}

# bats test_tags=unit_test
@test "check_required_vars_by_command() errors: Missing common required var" {
  export GH_ORG="test-org"
  unset ISSUE_TYPE_NAME
  export GH_TOKEN="dummy-token"

  run check_required_vars_by_command "delete"

  assert_failure
  assert_output --partial "Error: ISSUE_TYPE_NAME environment variable is required"
}

# bats test_tags=unit_test
@test "check_required_vars_by_command() errors: Missing command specific var" {
  export GH_ORG="test-org"
  export ISSUE_TYPE_NAME="TestType"
  unset ISSUE_TYPE_DESCRIPTION
  export ISSUE_TYPE_COLOR="BLUE"
  export GH_TOKEN="dummy-token"

  run check_required_vars_by_command "create"

  assert_failure
  assert_output --partial "Error: ISSUE_TYPE_DESCRIPTION environment variable is required"
}

# bats test_tags=unit_test
@test "check_required_vars_by_command() errors: Unknown command" {
  run check_required_vars_by_command "invalid_command"

  assert_failure
  assert_output --partial "Error: Unknown command 'invalid_command'"
}

# ============================================================================
# main()
# ============================================================================

# bats test_tags=integration_test
@test "main() works: create command" {
  # Mock valid gh api graphql response
  get_issue_type_empty_response="${BATS_TEST_DIRNAME}/fixtures/issue_type/get_issue_type_empty_response.json"
  create_issue_type_response="${BATS_TEST_DIRNAME}/fixtures/issue_type/create_issue_type_response.json"

  stub gh \
    "api graphql * : cat ${get_issue_type_empty_response}" \
    "api orgs/my-org --jq .node_id : echo 'O_kgDOBNoyCQ'" \
    "api graphql * : cat ${create_issue_type_response}"

  run main create

  assert_success
}

# bats test_tags=integration_test
@test "main() works: update command" {
  # Mock valid gh api graphql response
  get_issue_type_response="${BATS_TEST_DIRNAME}/fixtures/issue_type/get_issue_type_after_create_response.json"
  update_issue_type_response="${BATS_TEST_DIRNAME}/fixtures/issue_type/update_issue_type_response.json"

  stub gh \
    "api graphql * : cat ${get_issue_type_response}" \
    "api graphql * : cat ${update_issue_type_response}"

  run main update

  assert_success
}

# bats test_tags=integration_test
@test "main() works: delete command" {
  # Mock valid gh api graphql response
  get_issue_type_response="${BATS_TEST_DIRNAME}/fixtures/issue_type/get_issue_type_after_create_response.json"
  delete_issue_type_response="${BATS_TEST_DIRNAME}/fixtures/issue_type/delete_issue_type_response.json"

  stub gh \
    "api graphql * : cat ${get_issue_type_response}" \
    "api graphql * : cat ${delete_issue_type_response}"

  run main delete

  assert_success
}

# bats test_tags=integration_test
@test "main() errors: no arguments" {
  run main

  assert_failure
  assert_output --partial "Usage:"
}

# bats test_tags=integration_test
@test "main() errors: create command with missing description var" {
  unset ISSUE_TYPE_DESCRIPTION

  run main create

  assert_failure
  assert_output --partial "Error: ISSUE_TYPE_DESCRIPTION environment variable is required"
}

# bats test_tags=integration_test
@test "main() errors: update command with missing color var" {
  unset ISSUE_TYPE_COLOR

  run main update

  assert_failure
  assert_output --partial "Error: ISSUE_TYPE_COLOR environment variable is required"
}

# bats test_tags=integration_test
@test "main() works: create command when Issue Type already exists exits with 0" {
  # Mock Issue Type found with check_issue_type_exists()
  get_issue_type_after_create_response="${BATS_TEST_DIRNAME}/fixtures/issue_type/get_issue_type_after_create_response.json"

  stub gh \
    "api graphql * : cat ${get_issue_type_after_create_response}"

  run main create

  assert_success
}

# bats test_tags=integration_test
@test "main() errors: update command when Issue Type doesn't exist" {
  # Mock Issue Type not found with check_issue_type_exists()
  get_issue_type_empty_response="${BATS_TEST_DIRNAME}/fixtures/issue_type/get_issue_type_empty_response.json"

  stub gh \
    "api graphql * : cat ${get_issue_type_empty_response}"

  run main update

  assert_failure
  assert_output --partial "GitHub Issue Type 'Hoge' not found"
  assert_output --partial "Aborting update..."
}

# bats test_tags=integration_test
@test "main() errors: delete command when Issue Type doesn't exist" {
  # Mock Issue Type not found with check_issue_type_exists()
  get_issue_type_empty_response="${BATS_TEST_DIRNAME}/fixtures/issue_type/get_issue_type_empty_response.json"

  stub gh \
    "api graphql * : cat ${get_issue_type_empty_response}"

  run main delete

  assert_failure
  assert_output --partial "GitHub Issue Type 'Hoge' not found"
  assert_output --partial "Aborting deletion..."
}

# bats test_tags=integration_test
@test "main() errors: create command fails at create graphql request" {
  # Mock invalid gh api graphql response
  get_issue_type_empty_response="${BATS_TEST_DIRNAME}/fixtures/issue_type/get_issue_type_empty_response.json"
  error_response="${BATS_TEST_DIRNAME}/fixtures/error/bad_credentials.json"

  stub gh \
    "api graphql * : cat ${get_issue_type_empty_response}" \
    "api orgs/my-org --jq .node_id : echo 'O_kgDOBNoyCQ'" \
    "api graphql * : cat ${error_response} >&2 && exit 1"

  run main create

  assert_failure
  assert_output --partial "issue_type/create_issue_type.graphql API Request failed"
}

# bats test_tags=integration_test
@test "main() errors: update command fails at update graphql request" {
  # Mock invalid gh api graphql response
  get_issue_type_after_create_response="${BATS_TEST_DIRNAME}/fixtures/issue_type/get_issue_type_after_create_response.json"
  error_response="${BATS_TEST_DIRNAME}/fixtures/error/bad_credentials.json"

  stub gh \
    "api graphql * : cat ${get_issue_type_after_create_response}" \
    "api graphql * : cat ${error_response} >&2 && exit 1"

  run main update

  assert_failure
  assert_output --partial "issue_type/update_issue_type.graphql API Request failed"
}

# bats test_tags=integration_test
@test "main() errors: delete command fails at delete graphql request" {
  # Mock invalid gh api graphql response
  get_issue_type_after_create_response="${BATS_TEST_DIRNAME}/fixtures/issue_type/get_issue_type_after_create_response.json"
  error_response="${BATS_TEST_DIRNAME}/fixtures/error/bad_credentials.json"

  stub gh \
    "api graphql * : cat ${get_issue_type_after_create_response}" \
    "api graphql * : cat ${error_response} >&2 && exit 1"

  run main delete

  assert_failure
  assert_output --partial "issue_type/delete_issue_type.graphql API Request failed"
}
