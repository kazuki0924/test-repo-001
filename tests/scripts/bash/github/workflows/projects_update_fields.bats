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
  export PROJECT_ITEM_FIELD_NAME="Urgency"
  export PROJECT_ITEM_FIELD_VALUE="High"
  export GH_TOKEN="dummy-token"
}

# Clean up after tests
teardown() {
  # Unstub all stubbed commands
  unstub gh 2>/dev/null || true
  unstub jq 2>/dev/null || true
  unstub date 2>/dev/null || true

  # Unset test environment variables
  unset GH_ORG GH_REPO_NAME ISSUE_NUMBER PROJECT_ITEM_FIELD_NAME PROJECT_ITEM_FIELD_VALUE GH_TOKEN DEBUG_MODE
}

# ============================================================================
# get_project_id_and_project_item_id()
# ============================================================================

# bats test_tags=unit_test
@test "get_project_id_and_project_item_id() works: Returns project ID and item ID" {
  get_project_items_response="${BATS_TEST_DIRNAME:?}/fixtures/project/get_project_items_response_with_project.json"

  stub gh \
    "api graphql * : cat ${get_project_items_response}"

  run get_project_id_and_project_item_id "my-org" "project-a" "42"

  assert_success
  assert_output --partial "PVT_kwDOBNoyCc4A2cvE"
  assert_output --partial "PVTI_lADOBNoyCc4A2cvEzgZviMU"
}

# bats test_tags=unit_test
@test "get_project_id_and_project_item_id() errors: No open project found" {
  get_project_items_response="${BATS_TEST_DIRNAME}/fixtures/project/get_project_items_response_no_project.json"

  stub gh \
    "api graphql * : cat ${get_project_items_response}"

  run get_project_id_and_project_item_id "my-org" "project-a" "42"

  assert_failure 1
}

# bats test_tags=unit_test
@test "get_project_id_and_project_item_id() errors: gh API request fails" {
  stub gh \
    "api graphql * : echo 'API Error' && exit 1"

  run get_project_id_and_project_item_id "my-org" "project-a" "42"

  assert_failure 2
}

# bats test_tags=unit_test
@test "get_project_id_and_project_item_id() errors: jq parsing fails for Project node extraction" {
  stub gh \
    "api graphql * : echo 'invalid json'"

  stub jq \
    "-r * : exit 1"

  run get_project_id_and_project_item_id "my-org" "project-a" "42"

  assert_failure 2
}

# bats test_tags=unit_test
@test "get_project_id_and_project_item_id() works: Debug mode shows project title" {
  export DEBUG_MODE="true"
  get_project_items_response="${BATS_TEST_DIRNAME}/fixtures/project/get_project_items_response_with_project.json"

  stub gh \
    "api graphql * : cat ${get_project_items_response}"

  run get_project_id_and_project_item_id "my-org" "project-a" "42"

  assert_success
}

# ============================================================================
# get_field_info()
# ============================================================================

# bats test_tags=unit_test
@test "get_field_info() works: Returns single select field info" {
  fixture="${BATS_TEST_DIRNAME}/fixtures/project/get_project_status_response_with_single_select.json"

  stub gh \
    "api graphql * : cat ${fixture}"

  run get_field_info "PVTI_item1" "Urgency" "High"

  assert_success
  assert_output --partial "PVTF_field2"
  assert_output --partial "single_select"
  assert_output --partial "urgency2"
}

# bats test_tags=unit_test
@test "get_field_info() works: Returns iteration field info" {
  fixture="${BATS_TEST_DIRNAME}/fixtures/project/get_project_status_response_with_iteration.json"

  stub gh \
    "api graphql * : cat ${fixture}"

  run get_field_info "PVTI_item1" "Sprint" "@current"

  assert_success
  assert_output --partial "PVTF_iter1"
  assert_output --partial "iteration"
  assert_output --partial "@current"
}

# bats test_tags=unit_test
@test "get_field_info() works: Returns text field info" {
  fixture="${BATS_TEST_DIRNAME}/fixtures/project/get_project_status_response_with_text.json"

  stub gh \
    "api graphql * : cat ${fixture}"

  run get_field_info "PVTI_item1" "Notes" "Some text"

  assert_success
  assert_output --partial "PVTF_text1"
  assert_output --partial "text"
  assert_output --partial "Some text"
}

# bats test_tags=unit_test
@test "get_field_info() works: Returns date field info" {
  fixture="${BATS_TEST_DIRNAME}/fixtures/project/get_project_status_response_with_text.json"

  stub gh \
    "api graphql * : cat ${fixture}"

  run get_field_info "PVTI_item1" "Notes" "2025-01-01"

  assert_success
  assert_output --partial "PVTF_text1"
  assert_output --partial "date"
  assert_output --partial "2025-01-01"
}

# bats test_tags=unit_test
@test "get_field_info() errors: gh API request fails" {
  stub gh \
    "api graphql * : echo 'API Error' && exit 1"

  run get_field_info "PVTI_item1" "Urgency" "High"

  assert_failure 2
}

# bats test_tags=unit_test
@test "get_field_info() errors: Field not found" {
  fixture="${BATS_TEST_DIRNAME}/fixtures/project/get_project_status_response_with_text.json"

  stub gh \
    "api graphql * : cat ${fixture}"

  run get_field_info "PVTI_item1" "NonExistentField" "value"

  assert_failure 1
}

# bats test_tags=unit_test
@test "get_field_info() errors: Single select option not found" {
  fixture="${BATS_TEST_DIRNAME}/fixtures/project/get_project_status_response_with_single_select.json"

  stub gh \
    "api graphql * : cat ${fixture}"

  run get_field_info "PVTI_item1" "Urgency" "NonExistentOption"

  assert_failure 1
}

# bats test_tags=unit_test
@test "get_field_info() works: Debug mode shows field details" {
  export DEBUG_MODE="true"
  fixture="${BATS_TEST_DIRNAME}/fixtures/project/get_project_status_response_with_single_select.json"

  stub gh \
    "api graphql * : cat ${fixture}"

  run get_field_info "PVTI_item1" "Urgency" "High"

  assert_success
}

# ============================================================================
# get_iteration_id()
# ============================================================================

# bats test_tags=unit_test
@test "get_iteration_id() works: Resolves @next iteration" {
  fixture="${BATS_TEST_DIRNAME}/fixtures/project/get_project_iterations_response.json"

  stub gh \
    "api graphql * : cat ${fixture}"

  run get_iteration_id "PVT_project1" "PVTF_iter1" "@next"

  assert_success
  assert_output "PVTI_next"
}

# bats test_tags=unit_test
@test "get_iteration_id() works: Resolves @previous iteration" {
  fixture="${BATS_TEST_DIRNAME}/fixtures/project/get_project_iterations_response.json"

  stub gh \
    "api graphql * : cat ${fixture}"

  run get_iteration_id "PVT_project1" "PVTF_iter1" "@previous"

  assert_success
  assert_output "PVTI_current"
}

# bats test_tags=unit_test
@test "get_iteration_id() works: Resolves iteration by name" {
  fixture="${BATS_TEST_DIRNAME}/fixtures/project/get_project_iterations_response.json"

  stub gh \
    "api graphql * : cat ${fixture}"

  run get_iteration_id "PVT_project1" "PVTF_iter1" "Sprint Next"

  assert_success
  assert_output "PVTI_next"
}

# bats test_tags=unit_test
@test "get_iteration_id() errors: gh API request fails" {
  stub gh \
    "api graphql * : echo 'API Error' && exit 1"

  run get_iteration_id "PVT_project1" "PVTF_iter1" "@current"

  assert_failure 2
}

# bats test_tags=unit_test
@test "get_iteration_id() errors: Iteration name not found" {
  fixture="${BATS_TEST_DIRNAME}/fixtures/project/get_project_iterations_response.json"

  stub gh \
    "api graphql * : cat ${fixture}"

  run get_iteration_id "PVT_project1" "PVTF_iter1" "NonExistent Sprint"

  assert_failure 1
}

# ============================================================================
# update_project_item_field()
# ============================================================================

# bats test_tags=unit_test
@test "update_project_item_field() works: Updates single_select field" {
  stub gh \
    "api graphql * : echo '{\"data\": {\"updateProjectV2ItemFieldValue\": {\"projectV2Item\": {\"id\": \"PVTI_item1\"}}}}'"

  run update_project_item_field "PVT_project1" "PVTI_item1" "PVTF_field1" "single_select" "option1"

  assert_success
}

# bats test_tags=unit_test
@test "update_project_item_field() works: Updates date field" {
  stub gh \
    "api graphql * : echo '{\"data\": {\"updateProjectV2ItemFieldValue\": {\"projectV2Item\": {\"id\": \"PVTI_item1\"}}}}'"

  run update_project_item_field "PVT_project1" "PVTI_item1" "PVTF_field1" "date" "2025-01-01"

  assert_success
}

# bats test_tags=unit_test
@test "update_project_item_field() works: Updates iteration field" {
  stub gh \
    "api graphql * : echo '{\"data\": {\"updateProjectV2ItemFieldValue\": {\"projectV2Item\": {\"id\": \"PVTI_item1\"}}}}'"

  run update_project_item_field "PVT_project1" "PVTI_item1" "PVTF_field1" "iteration" "PVTI_iter1"

  assert_success
}

# bats test_tags=unit_test
@test "update_project_item_field() works: Updates text field" {
  stub gh \
    "api graphql * : echo '{\"data\": {\"updateProjectV2ItemFieldValue\": {\"projectV2Item\": {\"id\": \"PVTI_item1\"}}}}'"

  run update_project_item_field "PVT_project1" "PVTI_item1" "PVTF_field1" "text" "some text"

  assert_success
}

# bats test_tags=unit_test
@test "update_project_item_field() errors: Unsupported field type" {
  run update_project_item_field "PVT_project1" "PVTI_item1" "PVTF_field1" "unsupported" "value"

  assert_failure 1
}

# bats test_tags=unit_test
@test "update_project_item_field() errors: gh API fails for single_select" {
  stub gh \
    "api graphql * : echo 'API Error' && exit 1"

  run update_project_item_field "PVT_project1" "PVTI_item1" "PVTF_field1" "single_select" "option1"

  assert_failure 2
}

# bats test_tags=unit_test
@test "update_project_item_field() errors: gh API fails for date" {
  stub gh \
    "api graphql * : echo 'API Error' && exit 1"

  run update_project_item_field "PVT_project1" "PVTI_item1" "PVTF_field1" "date" "2025-01-01"

  assert_failure 2
}

# bats test_tags=unit_test
@test "update_project_item_field() errors: gh API fails for iteration" {
  stub gh \
    "api graphql * : echo 'API Error' && exit 1"

  run update_project_item_field "PVT_project1" "PVTI_item1" "PVTF_field1" "iteration" "PVTI_iter1"

  assert_failure 2
}

# bats test_tags=unit_test
@test "update_project_item_field() errors: gh API fails for text" {
  stub gh \
    "api graphql * : echo 'API Error' && exit 1"

  run update_project_item_field "PVT_project1" "PVTI_item1" "PVTF_field1" "text" "some text"

  assert_failure 2
}

# ============================================================================
# main()
# ============================================================================

# bats test_tags=integration_test
@test "main() works: Completes successfully with single_select field" {
  get_project_items_response="${BATS_TEST_DIRNAME}/fixtures/project/get_project_items_response_with_project.json"
  get_field_response="${BATS_TEST_DIRNAME}/fixtures/project/get_project_status_response_with_single_select.json"

  stub gh \
    "api graphql --paginate --slurp * : cat ${get_project_items_response}" \
    "api graphql --paginate --slurp * : cat ${get_field_response}" \
    "api graphql * : echo '{\"data\": {\"updateProjectV2ItemFieldValue\": {\"projectV2Item\": {\"id\": \"PVTI_item1\"}}}}'"

  run main

  assert_success
}

# bats test_tags=integration_test
@test "main() errors: Missing environment variables" {
  local original="${GH_ORG}"
  unset GH_ORG

  run main

  assert_failure
  assert_output --partial "Error: GH_ORG environment variable is required"

  # Cleanup
  # shellcheck disable=SC2030
  export GH_ORG="${original}"
}

# bats test_tags=integration_test
@test "main() errors: Missing required binaries" {
  validations::check_required_bins() {
    echo "Error: 'gh' command not found"
    return 1
  }

  run main

  assert_failure
  assert_output --partial "Error: 'gh' command not found"
}

# bats test_tags=integration_test
@test "main() errors: Failure in get_project_id_and_project_item_id()" {
  stub gh \
    "api graphql * : echo 'API Error' && exit 1"

  run main

  assert_failure
}

# bats test_tags=integration_test
@test "main() errors: Failure in get_field_info()" {
  get_project_items_response="${BATS_TEST_DIRNAME}/fixtures/project/get_project_items_response_with_project.json"

  stub gh \
    "api graphql --paginate --slurp * : cat ${get_project_items_response}" \
    "api graphql --paginate --slurp * : echo 'API Error' && exit 1"

  run main

  assert_failure
}
