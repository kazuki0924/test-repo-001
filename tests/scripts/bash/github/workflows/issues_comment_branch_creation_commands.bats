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
  export ISSUE_TYPE="Feature"
  export ISSUE_TITLE="terraform: network module"
  export ISSUE_NUMBER="42"
  export GH_TOKEN="dummy-token"
}

# Clean up after tests
teardown() {
  # Unstub all stubbed commands
  unstub gh 2>/dev/null || true

  # Unset test environment variables
  unset ISSUE_TYPE ISSUE_TITLE ISSUE_NUMBER GH_TOKEN
}

# ============================================================================
# determine_branch_prefix()
# ============================================================================

# bats test_tags=unit_test
@test "determine_branch_prefix() works: Returns fix for Bug type" {
  run determine_branch_prefix "Bug"

  assert_success
  assert_output "fix"
}

# bats test_tags=unit_test
@test "determine_branch_prefix() works: Returns feat for Feature type" {
  run determine_branch_prefix "Feature"

  assert_success
  assert_output "feat"
}

# bats test_tags=unit_test
@test "determine_branch_prefix() works: Returns docs for Documentation type" {
  run determine_branch_prefix "Documentation"

  assert_success
  assert_output "docs"
}

# bats test_tags=unit_test
@test "determine_branch_prefix() works: Returns perf for Performance type" {
  run determine_branch_prefix "Performance"

  assert_success
  assert_output "perf"
}

# bats test_tags=unit_test
@test "determine_branch_prefix() works: Returns refactor for Refactor type" {
  run determine_branch_prefix "Refactor"

  assert_success
  assert_output "refactor"
}

# bats test_tags=unit_test
@test "determine_branch_prefix() works: Returns ci for CI type" {
  run determine_branch_prefix "CI"

  assert_success
  assert_output "ci"
}

# bats test_tags=unit_test
@test "determine_branch_prefix() works: Returns build for Build type" {
  run determine_branch_prefix "Build"

  assert_success
  assert_output "build"
}

# bats test_tags=unit_test
@test "determine_branch_prefix() works: Returns test for Test type" {
  run determine_branch_prefix "Test"

  assert_success
  assert_output "test"
}

# bats test_tags=unit_test
@test "determine_branch_prefix() works: Returns style for Style type" {
  run determine_branch_prefix "Style"

  assert_success
  assert_output "style"
}

# bats test_tags=unit_test
@test "determine_branch_prefix() works: Returns chore for Chore type" {
  run determine_branch_prefix "Chore"

  assert_success
  assert_output "chore"
}

# bats test_tags=unit_test
@test "determine_branch_prefix() works: Exits with success and logs message for unknown type" {
  run determine_branch_prefix "UnknownType"

  assert_success
  assert_output --partial "Unsupported GitHub Issue Type: UnknownType"
}

# ============================================================================
# sanitize_title()
# ============================================================================

# bats test_tags=unit_test
@test "sanitize_title() works: Handles special characters" {
  run sanitize_title "terraform: network module!"

  assert_success
  assert_output "terraform-network-module"
}

# bats test_tags=unit_test
@test "sanitize_title() works: Handles consecutive special characters" {
  run sanitize_title "Multiple::: --- Dashes and   Spaces"

  assert_success
  assert_output "multiple-dashes-and-spaces"
}

# bats test_tags=unit_test
@test "sanitize_title() works: Handles empty title" {
  run sanitize_title ""

  assert_success
  assert_output ""
}

# bats test_tags=unit_test
@test "sanitize_title() works: Removes leading and trailing dashes" {
  run sanitize_title "-title with dashes-"

  assert_success
  assert_output "title-with-dashes"
}

# ============================================================================
# create_branch_name()
# ============================================================================

# bats test_tags=unit_test
@test "create_branch_name() works: Creates branch name with all components" {
  run create_branch_name "fix" "42" "terraform-fix-vpc"

  assert_success
  assert_output "fix/issue-42/terraform-fix-vpc"
}

# bats test_tags=unit_test
@test "create_branch_name() works: Handles empty title" {
  run create_branch_name "feat" "42" ""

  assert_success
  assert_output "feat/issue-42/"
}

# ============================================================================
# generate_comment_body()
# ============================================================================

# bats test_tags=unit_test
@test "generate_comment_body() works: Includes all expected commands" {
  run generate_comment_body "42" "fix/issue-42/terraform-fix-vpc"

  assert_success
  assert_output --partial "gh issue develop 42"
  assert_output --partial "--name fix/issue-42/terraform-fix-vpc"
  assert_output --partial "git checkout -b fix/issue-42/terraform-fix-vpc"
}

# ============================================================================
# post_comment()
# ============================================================================

# bats test_tags=unit_test
@test "post_comment() works: Comment successfully added" {
  # Mock valid gh command
  stub gh \
    "issue comment * : echo 'Successfully added branch creation comment to issue #42'"

  run post_comment "42" "Test comment"

  assert_success
  assert_output --partial "Successfully added branch creation comment to issue #42"
}

# bats test_tags=unit_test
@test "post_comment() errors: Command fails" {
  # Mock invalid gh command
  stub gh \
    "issue comment * : echo 'Error: Failed to add comment' && exit 1"

  run post_comment "42" "Test comment"

  assert_failure
  assert_output --partial "Error: Failed to comment on GitHub Issue #42"
}

# ============================================================================
# main()
# ============================================================================

# bats test_tags=integration_test
@test "main() works: Completes the full workflow" {
  # Mock valid gh command
  stub gh \
    "issue comment * : echo 'Successfully added branch creation comment to issue #42'"

  run main

  assert_success
}

# bats test_tags=integration_test
@test "main() errors: gh command fails" {
  # Mock invalid gh command
  stub gh \
    "issue comment * : echo 'Error: Failed to add comment' && exit 1"

  run main

  assert_failure
  assert_output --partial "Error: Failed to comment on GitHub Issue #42"
}

# bats test_tags=integration_test
@test "main() errors: Missing required variables" {
  # Temporarily unset a required variable
  local original_issue_type="${ISSUE_TYPE}"
  unset ISSUE_TYPE

  run main

  assert_failure
  assert_output --partial "Error: ISSUE_TYPE environment variable is required"

  # Cleanup
  # shellcheck disable=SC2030
  export ISSUE_TYPE="${original_issue_type}"
}

# bats test_tags=integration_test
@test "main() errors: Missing required binaries" {
  # Mock the validations::check_required_bins function to fail
  validations::check_required_bins() {
    echo "Error: 'gh' command not found"
    return 1
  }

  run main

  assert_failure
  assert_output --partial "Error: 'gh' command not found"
}

# bats test_tags=integration_test
@test "main() exits normally: With unsupported issue type" {
  # Set an unsupported issue type
  local original_issue_type="${ISSUE_TYPE}"
  export ISSUE_TYPE="Unsupported"

  run main

  assert_success
  assert_output --partial "Unsupported GitHub Issue Type: Unsupported"

  # Cleanup
  export ISSUE_TYPE="${original_issue_type}"
}

# bats test_tags=integration_test
@test "main() works: Handles edge case inputs" {
  # Set special characters in title and a different issue type
  local original_title="${ISSUE_TITLE}"
  local original_type="${ISSUE_TYPE}"

  export ISSUE_TITLE="--Special!!!  Characters  ##  Test--"
  export ISSUE_TYPE="Bug"

  # Mock valid gh command
  stub gh \
    "issue comment * : echo 'Successfully added branch creation comment to issue #42'"

  run main

  assert_success

  # Cleanup
  export ISSUE_TITLE="${original_title}"
  export ISSUE_TYPE="${original_type}"
}
