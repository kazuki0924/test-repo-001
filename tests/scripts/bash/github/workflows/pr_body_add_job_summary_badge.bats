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
  export GITHUB_OWNER="my-org"
  export GITHUB_REPO_NAME="project-a"
  export GITHUB_RUN_ID="1234567890"
  export GITHUB_WORKFLOW="Test Workflow"
  export PR_NUMBER="42"
  export PR_BODY="# Description"
  export GH_TOKEN="dummy-token"
}

# Clean up after tests
teardown() {
  # Unstub all stubbed commands
  unstub gh 2>/dev/null || true
  unstub jq 2>/dev/null || true

  # Unset test environment variables
  unset GITHUB_OWNER GITHUB_REPO_NAME GITHUB_RUN_ID GITHUB_WORKFLOW PR_NUMBER PR_BODY GH_TOKEN
}

# ============================================================================
# create_github_actions_job_summary_badge()
# ============================================================================

# bats test_tags=unit_test
@test "create_github_actions_job_summary_badge() works: Creates proper badge markdown" {
  run create_github_actions_job_summary_badge "my-org" "project-a" "1234567890" "Test Workflow"

  assert_success
  assert_output --partial "![Static Badge](https://img.shields.io/badge/Job%20Summary-Test%20Workflow-blue)"
  assert_output --partial "https://github.com/my-org/project-a/actions/runs/1234567890"
  assert_output --partial "[![Static Badge](https://img.shields.io/badge/Job%20Summary-Test%20Workflow-blue)](https://github.com/my-org/project-a/actions/runs/1234567890)"
}

# ============================================================================
# generate_pr_body()
# ============================================================================

# bats test_tags=unit_test
@test "generate_pr_body() works: Adds new badge when badge doesn't exist" {
  local badge="![Static Badge](https://img.shields.io/badge/Job%20Summary-Test%20Workflow-blue)"

  run generate_pr_body "${badge}" "Test Workflow" "${PR_BODY}"

  assert_success
  assert_output --partial "# Description"
  assert_output --partial "${badge}"
}

# bats test_tags=unit_test
@test "generate_pr_body() works: Replaces existing badge when badge exists" {
  local old_badge="[![Static Badge](https://img.shields.io/badge/Job%20Summary-Test%20Workflow-blue)](https://github.com/my-org/project-a/actions/runs/1234567890)"
  local pr_body="# Description
${old_badge}"
  local new_badge="[![Static Badge](https://img.shields.io/badge/Job%20Summary-Test%20Workflow-blue)](https://github.com/my-org/project-a/actions/runs/1234567891)"

  run generate_pr_body "${new_badge}" "Test Workflow" "${pr_body}"

  assert_success
  assert_output --partial "${new_badge}"
  refute_output --partial "${old_badge}"
}

# ============================================================================
# update_pr()
# ============================================================================

# bats test_tags=unit_test
@test "update_pr() works: Successfully updates PR body" {
  stub gh \
    "pr edit 42 --body * : echo 'PR body updated successfully'"

  run update_pr "42" "Updated body content"

  assert_success
}

# bats test_tags=unit_test
@test "update_pr() errors: Failed to update PR body" {
  stub gh \
    "pr edit 42 --body * : echo 'Error: failed to update PR' >&2 && exit 1"

  run update_pr "42" "Updated body content"

  assert_failure 2
  assert_output --partial "Failed to update PR #42"
}

# ============================================================================
# main()
# ============================================================================

# bats test_tags=unit_test
@test "main() works: Complete workflow" {
  SKIP_LOG=0

  stub gh \
    "pr edit 42 --body * : echo 'PR body updated successfully'"

  run main

  assert_success
  assert_output --partial "Updating PR #42's body in my-org/project-a with a badge for the Job Summary of workflow 'Test Workflow'"
  assert_output --partial "Updated PR #42's body successfully"
}

# bats test_tags=unit_test
@test "main() errors: Missing GITHUB_OWNER environment variable" {
  unset GITHUB_OWNER

  run main

  assert_failure
  assert_output --partial "GITHUB_OWNER"
}

# bats test_tags=unit_test
@test "main() errors: Missing GITHUB_REPO_NAME environment variable" {
  unset GITHUB_REPO_NAME

  run main

  assert_failure
  assert_output --partial "GITHUB_REPO_NAME"
}

# bats test_tags=unit_test
@test "main() errors: Missing GITHUB_RUN_ID environment variable" {
  unset GITHUB_RUN_ID

  run main

  assert_failure
  assert_output --partial "GITHUB_RUN_ID"
}

# bats test_tags=unit_test
@test "main() errors: Missing GITHUB_WORKFLOW environment variable" {
  unset GITHUB_WORKFLOW

  run main

  assert_failure
  assert_output --partial "GITHUB_WORKFLOW"
}

# bats test_tags=unit_test
@test "main() errors: Missing PR_NUMBER environment variable" {
  unset PR_NUMBER

  run main

  assert_failure
  assert_output --partial "PR_NUMBER"
}

# bats test_tags=unit_test
@test "main() errors: Missing PR_BODY environment variable" {
  unset PR_BODY

  run main

  assert_failure
  assert_output --partial "PR_BODY"
}

# bats test_tags=unit_test
@test "main() errors: Missing GH_TOKEN environment variable" {
  unset GH_TOKEN

  run main

  assert_failure
  assert_output --partial "GH_TOKEN"
}

# bats test_tags=unit_test
@test "main() errors: Missing required binaries" {
  # Mock validations::check_required_bins to fail
  validations::check_required_bins() {
    # shellcheck disable=SC2317
    echo "Error: Required binaries not found"
    # shellcheck disable=SC2317
    exit 1
  }

  run main

  assert_failure 1
  assert_output --partial "Error: Required binaries not found"

  # Restore original functions
  unset -f validations::check_required_bins
}

# bats test_tags=unit_test
@test "main() errors: gh command fails" {
  stub gh \
    "pr edit 42 --body * : echo 'Error: failed to update PR' >&2 && exit 1"

  run main

  assert_failure 2
  assert_output --partial "Failed to update PR #42"
}

# Contains AI-generated edits. Instructions: .github/instructions/bats.instructions.md
