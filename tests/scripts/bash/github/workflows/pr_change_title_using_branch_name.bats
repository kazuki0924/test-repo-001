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
  export BRANCH_NAME="feat/issue-123/github-add-new-feature"
  export PR_NUMBER="42"
  export GH_TOKEN="dummy-token"
}

# Clean up after tests
teardown() {
  # Unstub all stubbed commands
  unstub gh 2>/dev/null || true

  # Unset test environment variables
  unset BRANCH_NAME PR_NUMBER GH_TOKEN
}

# ============================================================================
# parse_branch_name_to_pr_title()
# ============================================================================

# bats test_tags=unit_test
@test "parse_branch_name_to_pr_title() works: Feature branch with scope" {
  run parse_branch_name_to_pr_title "feat/issue-123/github-add-new-feature"

  assert_success
  assert_output "feat(github): add new feature"
}

# bats test_tags=unit_test
@test "parse_branch_name_to_pr_title() works: Fix branch with scope" {
  run parse_branch_name_to_pr_title "fix/issue-456/api-fix-critical-bug"

  assert_success
  assert_output "fix(api): fix critical bug"
}

# bats test_tags=unit_test
@test "parse_branch_name_to_pr_title() works: Docs branch with scope" {
  run parse_branch_name_to_pr_title "docs/issue-789/root-readme-update-documentation"

  assert_success
  assert_output "docs(root): readme update documentation"
}

# ============================================================================
# update_pr_title()
# ============================================================================

# bats test_tags=unit_test
@test "update_pr_title() works: Successfully updates PR title" {
  stub gh \
    "pr edit * : echo 'PR title updated successfully'"

  run update_pr_title "42" "feat(github): add new feature"

  assert_success
}

# bats test_tags=unit_test
@test "update_pr_title() errors: Failed to update PR title" {
  stub gh \
    "pr edit * : echo 'Error: failed to update PR' >&2 && exit 1"

  run update_pr_title "42" "feat(github): add new feature"

  assert_failure 2
  assert_output --partial "Error: Failed to update title for PR #42"
}

# ============================================================================
# main()
# ============================================================================

# bats test_tags=unit_test
@test "main() works: Complete workflow" {
  SKIP_LOG=0

  stub gh \
    "pr edit * : echo 'PR title updated successfully'"

  run main

  assert_success
  assert_output --partial "Changing PR title based on branch name: 'feat/issue-123/github-add-new-feature'"
  assert_output --partial "Generated PR title: 'feat(github): add new feature'"
  assert_output --partial "Updating PR #42's title..."
  assert_output --partial "Successfully updated PR #42's title to: 'feat(github): add new feature'"
}

# bats test_tags=unit_test
@test "main() errors: Missing BRANCH_NAME environment variable" {
  unset BRANCH_NAME

  run main

  assert_failure
  assert_output --partial "Error: BRANCH_NAME environment variable is required"
}

# bats test_tags=unit_test
@test "main() errors: Missing PR_NUMBER environment variable" {
  unset PR_NUMBER

  run main
  assert_failure
  assert_output --partial "Error: PR_NUMBER environment variable is required"
}

# bats test_tags=unit_test
@test "main() errors: Missing GH_TOKEN environment variable" {
  unset GH_TOKEN

  run main

  assert_failure
  assert_output --partial "Error: GH_TOKEN environment variable is required"
}

# bats test_tags=unit_test
@test "main() errors: Missing gh command" {
  # Mock validations::check_required_bins to fail
  validations::check_required_bins() {
    # shellcheck disable=SC2317
    echo "Error: 'gh' command not found"
    # shellcheck disable=SC2317
    exit 1
  }

  run main

  assert_failure 1
  assert_output --partial "Error: 'gh' command not found"
}

# bats test_tags=unit_test
@test "main() errors: gh command fails" {
  stub gh \
    "pr edit * : echo 'Error: failed to update PR' >&2 && exit 1"

  run main

  assert_failure 2
  assert_output --partial "Failed to update title for PR #42"
}

# Contains AI-generated edits. Instructions: .github/instructions/bash.instructions.md
