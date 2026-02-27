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
  export GH_REPO_NAME="project-a"
  export ISSUE_NUMBER="42"
  export PROJECT_ITEM_STATUS="In Progress"
  export GH_TOKEN="dummy-token"
}

# Clean up after tests
teardown() {
  # Unstub all stubbed commands
  unstub gh 2>/dev/null || true
  unstub jq 2>/dev/null || true

  # Unset test environment variables
  unset GH_ORG GH_REPO_NAME ISSUE_NUMBER PROJECT_ITEM_STATUS GH_TOKEN
}

# ============================================================================
# get_project_id_and_project_item_id()
# ============================================================================

# bats test_tags=unit_test
@test "get_project_id_and_project_item_id() works: Returns project ID and item ID" {
  # Mock valid gh api graphql response
  get_project_items_response_with_project="${BATS_TEST_DIRNAME:?}/fixtures/project/get_project_items_response_with_project.json"

  stub gh \
    "api graphql * : cat ${get_project_items_response_with_project}"

  run get_project_id_and_project_item_id "my-org" "project-a" "42"

  assert_success
  assert_output --partial "PVT_kwDOBNoyCc4A2cvE"
  assert_output --partial "PVTI_lADOBNoyCc4A2cvEzgZviMU"
}

# bats test_tags=unit_test
@test "get_project_id_and_project_item_id() works: Works with mapfile" {
  # Mock valid gh api graphql response
  get_project_items_response_with_project="${BATS_TEST_DIRNAME}/fixtures/project/get_project_items_response_with_project.json"

  stub gh \
    "api graphql * : cat ${get_project_items_response_with_project}"

  local item_ids
  item_ids="$(get_project_id_and_project_item_id "my-org" "project-a" "42")"
  mapfile -t item_ids <<<"${item_ids}"

  assert [ "${item_ids[0]}" = "PVT_kwDOBNoyCc4A2cvE" ]
  assert [ "${item_ids[1]}" = "PVTI_lADOBNoyCc4A2cvEzgZviMU" ]
}

# bats test_tags=unit_test
@test "get_project_id_and_project_item_id() errors: No open project found" {
  # Mock valid gh api graphql response
  get_project_items_response_with_closed_project="${BATS_TEST_DIRNAME}/fixtures/project/get_project_items_response_with_closed_project.json"

  stub gh \
    "api graphql * : cat ${get_project_items_response_with_closed_project}"

  run get_project_id_and_project_item_id "my-org" "project-a" "42"

  assert_failure
  assert_output --partial "Error: No open GitHub Project found linked to GitHub Issue #42"
}

# bats test_tags=unit_test
@test "get_project_id_and_project_item_id() errors: gh API request fails" {
  # Mock invalid gh api graphql response
  error_response="${BATS_TEST_DIRNAME}/fixtures/error/bad_credentials.json"

  stub gh \
    "api graphql * : cat ${error_response} >&2 && exit 1"

  run get_project_id_and_project_item_id "my-org" "project-a" "42"

  assert_failure
  assert_output --partial "Error: project/get_project_items.graphql API Request failed"
}

# bats test_tags=unit_test
@test "get_project_id_and_project_item_id() errors: jq parsing fails for Project node extraction" {
  # Mock valid gh api graphql response
  get_project_items_response_with_project="${BATS_TEST_DIRNAME}/fixtures/project/get_project_items_response_with_project.json"

  stub gh \
    "api graphql * : cat ${get_project_items_response_with_project}"

  # Mock failing jq command
  stub jq \
    "-r * : exit 1"

  run get_project_id_and_project_item_id "my-org" "project-a" "42"

  assert_failure
  assert_output --partial "Error: Failed to parse project/get_project_items.graphql API Response with jq"
}

# bats test_tags=unit_test
@test "get_project_id_and_project_item_id() errors: jq parsing fails for Project ID extraction" {
  # Mock valid gh api graphql response
  get_project_items_response_with_project="${BATS_TEST_DIRNAME}/fixtures/project/get_project_items_response_with_project.json"

  stub gh \
    "api graphql * : cat ${get_project_items_response_with_project}"

  # Mock failing jq command
  project_node="${BATS_TEST_DIRNAME}/fixtures/project/project_node.json"

  stub jq \
    "-r * : cat ${project_node}" \
    "-r * : exit 1"

  run get_project_id_and_project_item_id "my-org" "project-a" "42"

  assert_failure
  assert_output --partial "Error: Failed to extract Project ID from project/get_project_items.graphql API Response with jq"
}

# bats test_tags=unit_test
@test "get_project_id_and_project_item_id() errors: jq parsing fails for Project Item ID extraction" {
  # Mock valid gh api graphql response
  get_project_items_response_with_project="${BATS_TEST_DIRNAME}/fixtures/project/get_project_items_response_with_project.json"

  stub gh \
    "api graphql * : cat ${get_project_items_response_with_project}"

  # Mock failing jq command
  project_node="${BATS_TEST_DIRNAME}/fixtures/project/project_node.json"

  stub jq \
    "-r * : cat ${project_node}" \
    "-r * : echo 'PVT_kwDOBNoyCc4A2cvE'" \
    "-r * : exit 1"

  run get_project_id_and_project_item_id "my-org" "project-a" "42"

  assert_failure
  assert_output --partial "Error: Failed to extract Project Item ID from project/get_project_items.graphql API Response with jq"
}

# bats test_tags=unit_test
@test "get_project_id_and_project_item_id() errors: jq parsing fails for Project title extraction in Debug mode" {
  # Enable DEBUG_MODE
  export DEBUG_MODE=1

  # Mock valid gh api graphql response
  get_project_items_response_with_project="${BATS_TEST_DIRNAME}/fixtures/project/get_project_items_response_with_project.json"

  stub gh \
    "api graphql * : cat ${get_project_items_response_with_project}"

  # Mock failing jq command
  project_node="${BATS_TEST_DIRNAME}/fixtures/project/project_node.json"

  stub jq \
    "-r * : cat ${project_node}" \
    "-r * : echo 'PVT_kwDOBNoyCc4A2cvE'" \
    "-r * : echo 'PVTI_lADOBNoyCc4A2cvEzgZviMU'" \
    "-r * : exit 1"

  run get_project_id_and_project_item_id "my-org" "project-a" "42"

  assert_failure
  assert_output --partial "Error: Failed to extract Project title from project/get_project_items.graphql API Response with jq"

  # Cleanup
  unset DEBUG_MODE
}

# ============================================================================
# get_status_field_and_option_ids()
# ============================================================================

# bats test_tags=unit_test
@test "get_status_field_and_option_ids() works: Returns status field ID and option ID" {
  # Mock valid gh api graphql response
  get_project_status_response="${BATS_TEST_DIRNAME}/fixtures/project/get_project_status_response_with_test_data.json"

  stub gh \
    "api graphql * : cat ${get_project_status_response}"

  local status_ids
  status_ids="$(get_status_field_and_option_ids "PVTI_lADOBNoyCc4A2cvEzgZviMU" "In Progress")"
  mapfile -t status_ids <<<"${status_ids}"

  assert [ "${status_ids[0]}" = "PVTSSF_lADOBNoyCc4A2cvEzgrwRlc" ]
  assert [ "${status_ids[1]}" = "47fc9ee4" ]
}

# bats test_tags=unit_test
@test "get_status_field_and_option_ids() works: Works with mapfile" {
  # Mock valid gh api graphql response
  get_project_status_response="${BATS_TEST_DIRNAME}/fixtures/project/get_project_status_response_with_test_data.json"

  stub gh \
    "api graphql * : cat ${get_project_status_response}"

  run get_status_field_and_option_ids "PVTI_lADOBNoyCc4A2cvEzgZviMU" "In Progress"

  assert_success
  assert_output --partial "PVTSSF_lADOBNoyCc4A2cvEzgrwRlc"
  assert_output --partial "47fc9ee4"
}

# bats test_tags=unit_test
@test "get_status_field_and_option_ids() errors: Invalid status name provided" {
  # Mock valid gh api graphql response
  get_project_status_response="${BATS_TEST_DIRNAME}/fixtures/project/get_project_status_response_with_test_data.json"

  stub gh \
    "api graphql * : cat ${get_project_status_response}"

  run get_status_field_and_option_ids "PVTI_lADOBNoyCc4A2cvEzgZviMU" "Invalid Status"

  assert_failure
  assert_output --partial "Error: No Status Option found with name 'Invalid Status'"
}

# bats test_tags=unit_test
@test "get_status_field_and_option_ids() errors: gh API request fails" {
  # Mock invalid gh api graphql response
  error_response="${BATS_TEST_DIRNAME}/fixtures/error/bad_credentials.json"

  stub gh \
    "api graphql * : cat ${error_response} >&2 && exit 1"

  run get_status_field_and_option_ids "PVTI_lADOBNoyCc4A2cvEzgZviMU" "In Progress"

  assert_failure
  assert_output --partial "Error: project/get_project_status.graphql API Request failed"
}

# bats test_tags=unit_test
@test "get_status_field_and_option_ids() errors: No status field found" {
  # Mock empty response with no status field
  get_project_status_empty_response="${BATS_TEST_DIRNAME}/fixtures/project/get_project_status_empty_response.json"

  stub gh \
    "api graphql * : cat ${get_project_status_empty_response}"

  run get_status_field_and_option_ids "PVTI_lADOBNoyCc4A2cvEzgZviMU" "In Progress"

  assert_failure
  assert_output --partial "Error: No Status Option found with name 'In Progress'"
}

# bats test_tags=unit_test
@test "get_status_field_and_option_ids() errors: jq parsing fails for available options" {
  # Mock valid gh api graphql response
  get_project_status_response="${BATS_TEST_DIRNAME}/fixtures/project/get_project_status_response_with_test_data.json"

  stub gh \
    "api graphql * : cat ${get_project_status_response}"

  # Mock failing jq command
  stub jq \
    "-r * : exit 1"

  run get_status_field_and_option_ids "PVTI_lADOBNoyCc4A2cvEzgZviMU" "In Progress"

  assert_failure
  assert_output --partial "Error: Failed to parse project/get_project_status.graphql API Response with jq"
}

# bats test_tags=unit_test
@test "get_status_field_and_option_ids() errors: jq parsing fails for Status Field ID extraction" {
  # Mock valid gh api graphql response
  get_project_status_response="${BATS_TEST_DIRNAME}/fixtures/project/get_project_status_response_with_test_data.json"

  stub gh \
    "api graphql * : cat ${get_project_status_response}"

  # Mock failing jq command
  status_node="${BATS_TEST_DIRNAME}/fixtures/project/status_node.json"

  stub jq \
    "-r * : cat ${status_node}" \
    "-r * : exit 1"

  run get_status_field_and_option_ids "PVTI_lADOBNoyCc4A2cvEzgZviMU" "In Progress"

  assert_failure
  assert_output --partial "Error: Failed to extract Status Field ID from project/get_project_status.graphql API Response with jq"
}

# bats test_tags=unit_test
@test "get_status_field_and_option_ids() errors: jq parsing fails for Status Options extraction" {
  # Mock valid gh api graphql response
  get_project_status_response="${BATS_TEST_DIRNAME}/fixtures/project/get_project_status_response_with_test_data.json"

  stub gh \
    "api graphql * : cat ${get_project_status_response}"

  # Mock failing jq command
  status_node="${BATS_TEST_DIRNAME}/fixtures/project/status_node.json"

  stub jq \
    "-r * : cat ${status_node}" \
    "-r * : echo 'PVTSSF_lADOBNoyCc4A2cvEzgrwRlc'" \
    "-r * : exit 1"

  run get_status_field_and_option_ids "PVTI_lADOBNoyCc4A2cvEzgZviMU" "In Progress"

  assert_failure
  assert_output --partial "Error: Failed to extract Status Options from project/get_project_status.graphql API Response with jq"
}

# bats test_tags=unit_test
@test "get_status_field_and_option_ids() errors: jq parsing fails for Status Option extraction" {
  # Mock valid gh api graphql response
  get_project_status_response="${BATS_TEST_DIRNAME}/fixtures/project/get_project_status_response_with_test_data.json"

  stub gh \
    "api graphql * : cat ${get_project_status_response}"

  # Mock failing jq command
  status_node="${BATS_TEST_DIRNAME}/fixtures/project/status_node.json"
  status_options="${BATS_TEST_DIRNAME}/fixtures/project/status_options.json"

  stub jq \
    "-r * : cat ${status_node}" \
    "-r * : echo 'PVTSSF_lADOBNoyCc4A2cvEzgrwRlc'" \
    "-r * : cat ${status_options}" \
    "-r * : exit 1"

  run get_status_field_and_option_ids "PVTI_lADOBNoyCc4A2cvEzgZviMU" "In Progress"

  assert_failure
  assert_output --partial "Error: Failed to extract Status Option from project/get_project_status.graphql API Response with jq"
}

# bats test_tags=unit_test
@test "get_status_field_and_option_ids() errors: jq parsing fails for Status Options names and IDs" {
  # Mock valid gh api graphql response
  get_project_status_response="${BATS_TEST_DIRNAME}/fixtures/project/get_project_status_response_with_test_data.json"

  stub gh \
    "api graphql * : cat ${get_project_status_response}"

  # Mock failing jq command
  status_node="${BATS_TEST_DIRNAME}/fixtures/project/status_node.json"
  status_options="${BATS_TEST_DIRNAME}/fixtures/project/status_options.json"

  stub jq \
    "-r * : cat ${status_node}" \
    "-r * : echo 'PVTSSF_lADOBNoyCc4A2cvEzgrwRlc'" \
    "-r * : cat ${status_options}" \
    "-r * : echo ''" \
    "-r * : exit 1"

  run get_status_field_and_option_ids "PVTI_lADOBNoyCc4A2cvEzgZviMU" "Non-existent Status"

  assert_failure
  assert_output --partial "Error: Failed to parse Status Options names and IDs from project/get_project_status.graphql API Response with jq"
}

# bats test_tags=unit_test
@test "get_status_field_and_option_ids() errors: jq parsing fails for Status Option ID extraction" {
  # Mock valid gh api graphql response
  get_project_status_response="${BATS_TEST_DIRNAME}/fixtures/project/get_project_status_response_with_test_data.json"

  stub gh \
    "api graphql * : cat ${get_project_status_response}"

  # Mock failing jq command
  status_node="${BATS_TEST_DIRNAME}/fixtures/project/status_node.json"
  status_options="${BATS_TEST_DIRNAME}/fixtures/project/status_options.json"
  status_option="${BATS_TEST_DIRNAME}/fixtures/project/status_option.json"

  stub jq \
    "-r * : cat ${status_node}" \
    "-r * : echo 'PVTSSF_lADOBNoyCc4A2cvEzgrwRlc'" \
    "-r * : cat ${status_options}" \
    "-r * : cat ${status_option}" \
    "-r * : exit 1"

  run get_status_field_and_option_ids "PVTI_lADOBNoyCc4A2cvEzgZviMU" "In Progress"

  assert_failure
  assert_output --partial "Error: Failed to extract Status Option ID from project/get_project_status.graphql API Response with jq"
}

# bats test_tags=unit_test
@test "get_status_field_and_option_ids() debug: Could not determine Status Field name" {
  # Enable DEBUG_MODE
  export DEBUG_MODE=true

  # Mock valid gh api graphql response
  get_project_status_response="${BATS_TEST_DIRNAME}/fixtures/project/get_project_status_response_with_test_data.json"
  stub gh \
    "api graphql * : cat ${get_project_status_response}"

  # Mock failing jq command
  status_node="${BATS_TEST_DIRNAME}/fixtures/project/status_node.json"
  status_options="${BATS_TEST_DIRNAME}/fixtures/project/status_options.json"
  status_option="${BATS_TEST_DIRNAME}/fixtures/project/status_option.json"

  stub jq \
    "-r * : cat ${status_node}" \
    "-r * : echo 'PVTSSF_lADOBNoyCc4A2cvEzgrwRlc'" \
    "-r * : cat ${status_options}" \
    "-r * : cat ${status_option}" \
    "-r * : echo '47fc9ee4'" \
    "-r * : exit 1"

  run get_status_field_and_option_ids "PVTI_lADOBNoyCc4A2cvEzgZviMU" "In Progress"

  assert_success
  assert_output --partial "PVTSSF_lADOBNoyCc4A2cvEzgrwRlc"
  assert_output --partial "47fc9ee4"

  # Cleanup
  unset DEBUG_MODE
}

# ============================================================================
# main()
# ============================================================================

# bats test_tags=integration_test
@test "main() works: Executes successfully with project" {
  # Mock valid gh api graphql response
  get_project_items_response_with_project="${BATS_TEST_DIRNAME}/fixtures/project/get_project_items_response_with_project.json"
  get_project_status_response="${BATS_TEST_DIRNAME}/fixtures/project/get_project_status_response_with_test_data.json"
  update_project_item_status_response="${BATS_TEST_DIRNAME}/fixtures/project/update_project_item_status_response.json"

  stub gh \
    "api graphql * : cat ${get_project_items_response_with_project}" \
    "api graphql * : cat ${get_project_status_response}" \
    "api graphql * : cat ${update_project_item_status_response}"

  run main

  assert_success
}

# bats test_tags=integration_test
@test "main() errors: No project found" {
  # Mock valid gh api response with no project
  get_project_items_response_with_no_project="${BATS_TEST_DIRNAME}/fixtures/project/get_project_items_response_no_project.json"

  stub gh \
    "api graphql * : cat ${get_project_items_response_with_no_project}"

  # Run main
  run main

  assert_failure
  assert_output --partial "Error: No open GitHub Project found linked to GitHub Issue #42"
}

# bats test_tags=integration_test
@test "main() errors: Missing environment variables" {
  # Unset a required variable
  unset ISSUE_NUMBER

  run main

  assert_failure
  assert_output --partial "Error: ISSUE_NUMBER environment variable is required"
}

# bats test_tags=integration_test
@test "main() errors: Missing required binaries" {
  # Mock validations::check_required_bins to fail
  validations::check_required_bins() {
    # shellcheck disable=SC2317
    echo "Error: Required binaries not found"
    # shellcheck disable=SC2317
    exit 1
  }

  run main

  assert_failure
  assert_output --partial "Error: Required binaries not found"

  # Restore original functions
  unset -f validations::check_required_bins
}

# bats test_tags=integration_test
@test "main() errors: Failure in get_project_id_and_project_item_id()" {
  # Mock invalid gh api graphql response
  error_response="${BATS_TEST_DIRNAME}/fixtures/error/bad_credentials.json"

  stub gh \
    "api graphql * : cat ${error_response} >&2 && exit 1"

  run main

  assert_failure
  assert_output --partial "Error: project/get_project_items.graphql API Request failed"
}

# bats test_tags=integration_test
@test "main() errors: Failure in get_status_field_and_option_ids()" {
  # Mock invalid gh api graphql response
  get_project_items_response_with_project="${BATS_TEST_DIRNAME}/fixtures/project/get_project_items_response_with_project.json"
  error_response="${BATS_TEST_DIRNAME}/fixtures/error/bad_credentials.json"

  stub gh \
    "api graphql * : cat ${get_project_items_response_with_project}" \
    "api graphql * : cat ${error_response} >&2 && exit 1"

  run main

  assert_failure
  assert_output --partial "Error: project/get_project_status.graphql API Request failed"
}

# bats test_tags=integration_test
@test "main() errors: Failure in update_project_item_status()" {
  # Mock invalid gh api graphql response
  get_project_items_response_with_project="${BATS_TEST_DIRNAME}/fixtures/project/get_project_items_response_with_project.json"
  get_project_status_response="${BATS_TEST_DIRNAME}/fixtures/project/get_project_status_response_with_test_data.json"
  error_response="${BATS_TEST_DIRNAME}/fixtures/error/bad_credentials.json"

  stub gh \
    "api graphql * : cat ${get_project_items_response_with_project}" \
    "api graphql * : cat ${get_project_status_response}" \
    "api graphql * : cat ${error_response} >&2 && exit 1"

  run main

  assert_failure
  assert_output --partial "Error: project/update_project_item_status.graphql API Request failed"
}
