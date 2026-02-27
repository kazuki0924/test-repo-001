#!/usr/bin/env bash
# Use the environment's bash interpreter for portability.

# --- Description ---
# E2E test for 105-ci-python workflow.
# Creates two PRs against dev: one with intentionally failing Python code and one with all-passing code.
# Waits for the workflow runs to complete and asserts expected outcomes.
# ---
# 105-ci-python ワークフローのE2Eテスト。
# devブランチに対して2つのPRを作成する: 意図的に失敗するPythonコードと全てパスするコード。
# ワークフロー実行完了を待ち、期待される結果を検証する。

# --- Unofficial bash strict mode ---
# -E: Enable ERR trap inheritance in functions, command substitutions, and subshells.
# -e: Exit when a command exits with a non-zero status.
# -u: Treat unset variables and parameters as an error and exit.
# -o pipefail: Causes a pipeline to return the exit status of the last command in the pipe that failed.
set -Eeuo pipefail

# --- Default shell options ---
# Treat failed globs as errors rather than expanding to the literal pattern.
shopt -s failglob
# Allow globs that match nothing to expand to nothing (empty string).
shopt -s nullglob
# Inherit error trapping to maintain errexit behavior in subshells and command substitutions
# inherit_errexit requires Bash 4.4+; skip on older versions (e.g. most macOS default is Bash 3.2)
if [[ ${BASH_VERSINFO[0]:-0} -gt 4 || (${BASH_VERSINFO[0]:-0} -eq 4 && ${BASH_VERSINFO[1]:-0} -ge 4) ]]; then
	shopt -s inherit_errexit
fi

# --- Default globals ---
# Removed " " from Internal Field Separator by default
IFS=$'\n\t'

# Environment variables required:
#   GH_TOKEN: GitHub token for authentication (needs repo + workflow scopes)
# ---
# Optional environment variables:
#   DEBUG_MODE: Enable debug mode (default: false)
#   BASE_BRANCH: Branch to target PRs against (default: dev)
#   CLEANUP: Whether to delete test branches and close PRs on completion (default: true)
#   WORKFLOW_TIMEOUT: Max seconds to wait for each workflow run (default: 300)
# ---
# Example E2E testing commands:
#
# NOTE:
# - Assumes GH_TOKEN is already set from sourcing .env file, etc.
# - Execute these commands from the root of the repository
#
# export GH_TOKEN="ghp_xxxx"
# bash ./scripts/bash/github/workflows/e2e_test_ci_python.sh
# ---
# refs:
# - Docs:
#   - GitHub CLI: https://cli.github.com/manual/

# --- Source shared functions ---
# shellcheck source=scripts/bash/lib/log.sh
source "$(dirname "${BASH_SOURCE[0]}")/../../lib/log.sh"
# shellcheck source=scripts/bash/lib/validations.sh
source "$(dirname "${BASH_SOURCE[0]}")/../../lib/validations.sh"

# --- Constants ---
declare -r WORKFLOW_NAME="105-ci-python"
declare TIMESTAMP
TIMESTAMP="$(date +%Y%m%d-%H%M%S)"
declare -r TIMESTAMP
declare -r BRANCH_FAIL="test/e2e-ci-python-fail-${TIMESTAMP}"
declare -r BRANCH_PASS="test/e2e-ci-python-pass-${TIMESTAMP}"

create_failing_python_files() {
  # Creates Python files that will fail all 4 CI jobs (ruff check, ruff format, mypy, pytest)
  # ---
  # Arguments:
  #   None
  # ---
  # Returns:
  #   0 on success

  log::info "Creating failing Python files..."

  mkdir -p scripts/python/e2e_test

  # File that fails ruff check (unused import, missing docstring) and ruff format (wrong quotes, no trailing newline)
  cat > scripts/python/e2e_test/failing_lint.py << 'PYEOF'
import os
import sys
def bad_function( x,y ):
    unused_var = 42
    return x+y
PYEOF

  # File that fails mypy (type errors)
  cat > scripts/python/e2e_test/failing_types.py << 'PYEOF'
def add(a: int, b: int) -> str:
    return a + b
PYEOF

  # File that fails pytest (assertion error)
  cat > scripts/python/e2e_test/test_failing.py << 'PYEOF'
def test_should_fail():
    assert 1 == 2, "This test is intentionally failing"
PYEOF
}

create_passing_python_files() {
  # Creates Python files that will pass all 4 CI jobs (ruff check, ruff format, mypy, pytest)
  # ---
  # Arguments:
  #   None
  # ---
  # Returns:
  #   0 on success

  log::info "Creating passing Python files..."

  mkdir -p scripts/python/e2e_test

  # Clean module file that passes ruff check and ruff format
  cat > scripts/python/e2e_test/__init__.py << 'PYEOF'
PYEOF

  # File that passes ruff check, ruff format, and mypy
  cat > scripts/python/e2e_test/passing_module.py << 'PYEOF'
"""E2E test module with valid Python code."""


def add(a: int, b: int) -> int:
    """Add two integers and return the result."""
    return a + b


def greet(name: str) -> str:
    """Return a greeting string for the given name."""
    return f"Hello, {name}!"
PYEOF

  # File that passes pytest
  cat > scripts/python/e2e_test/test_passing.py << 'PYEOF'
"""E2E test suite with passing tests."""

from scripts.python.e2e_test.passing_module import add, greet


def test_add() -> None:
    """Test that add returns the correct sum."""
    assert add(1, 2) == 3


def test_greet() -> None:
    """Test that greet returns the expected greeting."""
    assert greet("World") == "Hello, World!"
PYEOF
}

create_branch_and_pr() {
  # Creates a new branch from BASE_BRANCH, commits files, pushes, and opens a PR
  # ---
  # Arguments:
  #   $1: Branch name
  #   $2: PR title
  #   $3: PR body
  # ---
  # Returns:
  #   PR number (printed to stdout)
  # ---
  # Errors:
  #   exit 2 if git or gh commands fail

  declare -r branch_name="${1}"
  declare -r pr_title="${2}"
  declare -r pr_body="${3}"
  declare -r base_branch="${BASE_BRANCH:-dev}"

  log::info "Creating branch '${branch_name}' from '${base_branch}'..."

  git checkout "${base_branch}"
  git pull origin "${base_branch}"
  git checkout -b "${branch_name}"

  git add -A
  git commit -m "test(ci): ${pr_title}"

  if ! git push -u origin "${branch_name}"; then
    log::error "Failed to push branch '${branch_name}'"
    exit 2
  fi

  log::info "Creating PR for branch '${branch_name}'..."

  local pr_url
  if ! pr_url="$(gh pr create --base "${base_branch}" --head "${branch_name}" --title "${pr_title}" --body "${pr_body}")"; then
    log::error "Failed to create PR for branch '${branch_name}'"
    exit 2
  fi

  local pr_number
  pr_number="$(echo "${pr_url}" | grep -oE '[0-9]+$')"

  log::info "Created PR #${pr_number}: ${pr_url}"
  echo "${pr_number}"
}

wait_for_workflow_run() {
  # Waits for a workflow run triggered by a PR to complete and returns its conclusion
  # ---
  # Arguments:
  #   $1: Branch name to find the workflow run for
  # ---
  # Returns:
  #   Workflow conclusion string (printed to stdout): "success", "failure", "cancelled", etc.
  # ---
  # Errors:
  #   exit 2 if no workflow run is found or timeout is reached

  declare -r branch_name="${1}"
  declare -r timeout="${WORKFLOW_TIMEOUT:-300}"
  declare -r poll_interval=10
  local elapsed=0

  log::info "Waiting for '${WORKFLOW_NAME}' workflow run on branch '${branch_name}'..."

  # Wait for the workflow run to appear
  local run_id=""
  while [[ -z "${run_id}" ]]; do
    if [[ "${elapsed}" -ge "${timeout}" ]]; then
      log::error "Timeout waiting for workflow run to appear on branch '${branch_name}'"
      exit 2
    fi

    run_id="$(gh run list --workflow="${WORKFLOW_NAME}" --branch="${branch_name}" --limit=1 --json databaseId --jq '.[0].databaseId // empty' 2>/dev/null || true)"

    if [[ -z "${run_id}" ]]; then
      log::debug "No workflow run found yet, waiting ${poll_interval}s... (${elapsed}/${timeout}s)"
      sleep "${poll_interval}"
      elapsed=$((elapsed + poll_interval))
    fi
  done

  log::info "Found workflow run ID: ${run_id}"
  log::info "Waiting for run to complete (timeout: ${timeout}s)..."

  # Wait for the workflow run to complete
  local status=""
  while [[ "${status}" != "completed" ]]; do
    if [[ "${elapsed}" -ge "${timeout}" ]]; then
      log::error "Timeout waiting for workflow run ${run_id} to complete on branch '${branch_name}'"
      exit 2
    fi

    status="$(gh run view "${run_id}" --json status --jq '.status')"

    if [[ "${status}" != "completed" ]]; then
      log::debug "Run status: ${status}, waiting ${poll_interval}s... (${elapsed}/${timeout}s)"
      sleep "${poll_interval}"
      elapsed=$((elapsed + poll_interval))
    fi
  done

  local conclusion
  conclusion="$(gh run view "${run_id}" --json conclusion --jq '.conclusion')"

  log::info "Workflow run ${run_id} completed with conclusion: ${conclusion}"
  echo "${conclusion}"
}

cleanup_branch() {
  # Closes a PR and deletes the remote and local branch
  # ---
  # Arguments:
  #   $1: PR number
  #   $2: Branch name
  # ---
  # Returns:
  #   0 on success

  declare -r pr_number="${1}"
  declare -r branch_name="${2}"

  log::info "Cleaning up PR #${pr_number} and branch '${branch_name}'..."

  gh pr close "${pr_number}" --delete-branch 2>/dev/null || true
  git branch -D "${branch_name}" 2>/dev/null || true
}

assert_conclusion() {
  # Asserts that a workflow conclusion matches the expected value
  # ---
  # Arguments:
  #   $1: Test label
  #   $2: Expected conclusion
  #   $3: Actual conclusion
  # ---
  # Returns:
  #   0 on success
  # ---
  # Errors:
  #   exit 1 if assertion fails

  declare -r label="${1}"
  declare -r expected="${2}"
  declare -r actual="${3}"

  if [[ "${actual}" != "${expected}" ]]; then
    log::error "[FAIL] ${label}: expected '${expected}', got '${actual}'"
    exit 1
  fi

  log::info "[PASS] ${label}: conclusion is '${actual}' as expected"
}

main() {
  validations::check_required_vars "GH_TOKEN"
  validations::check_required_bins "gh" "git"

  declare -r base_branch="${BASE_BRANCH:-dev}"
  declare -r should_cleanup="${CLEANUP:-true}"

  log::info "=== E2E Test: ${WORKFLOW_NAME} ==="
  log::info "Base branch: ${base_branch}"
  log::info "Fail branch: ${BRANCH_FAIL}"
  log::info "Pass branch: ${BRANCH_PASS}"

  # Save current branch to restore later
  declare -r original_branch="$(git branch --show-current)"

  local pr_number_fail=""
  local pr_number_pass=""

  # --- Test 1: Failing PR ---
  log::info ""
  log::info "=== Test 1: Creating PR with failing Python code ==="

  create_failing_python_files

  pr_number_fail="$(create_branch_and_pr \
    "${BRANCH_FAIL}" \
    "e2e test: ci-python should fail" \
    "E2E test PR — this PR contains intentionally failing Python code to verify that the 105-ci-python workflow correctly detects failures in ruff check, ruff format, mypy, and pytest.")"

  # --- Test 2: Passing PR ---
  log::info ""
  log::info "=== Test 2: Creating PR with passing Python code ==="

  # Clean the working tree before creating the passing branch
  git checkout "${base_branch}"
  git clean -fd scripts/python/e2e_test 2>/dev/null || true

  create_passing_python_files

  pr_number_pass="$(create_branch_and_pr \
    "${BRANCH_PASS}" \
    "e2e test: ci-python should pass" \
    "E2E test PR — this PR contains valid Python code to verify that the 105-ci-python workflow passes all checks (ruff check, ruff format, mypy, pytest).")"

  # --- Wait for both workflow runs ---
  log::info ""
  log::info "=== Waiting for workflow runs ==="

  local conclusion_fail
  conclusion_fail="$(wait_for_workflow_run "${BRANCH_FAIL}")"

  local conclusion_pass
  conclusion_pass="$(wait_for_workflow_run "${BRANCH_PASS}")"

  # --- Assert results ---
  log::info ""
  log::info "=== Asserting results ==="

  assert_conclusion "Failing PR" "failure" "${conclusion_fail}"
  assert_conclusion "Passing PR" "success" "${conclusion_pass}"

  # --- Cleanup ---
  if [[ "${should_cleanup}" == "true" ]]; then
    log::info ""
    log::info "=== Cleanup ==="

    cleanup_branch "${pr_number_fail}" "${BRANCH_FAIL}"
    cleanup_branch "${pr_number_pass}" "${BRANCH_PASS}"

    # Remove test files from working tree
    git checkout "${original_branch}" 2>/dev/null || git checkout "${base_branch}"
    rm -rf scripts/python/e2e_test
  else
    log::info ""
    log::info "Skipping cleanup (CLEANUP=${should_cleanup})"
    log::info "Fail PR: #${pr_number_fail} (branch: ${BRANCH_FAIL})"
    log::info "Pass PR: #${pr_number_pass} (branch: ${BRANCH_PASS})"

    git checkout "${original_branch}" 2>/dev/null || git checkout "${base_branch}"
  fi

  log::info ""
  log::info "=== E2E Test Complete: All assertions passed ==="
}

# Execute main function when shell runs script directly (not sourced)
# coverage-ignore-begin
if [[ "${BASH_SOURCE[0]}" == "${0}" ]]; then
  main
fi
# coverage-ignore-end

# Contains AI-generated edits. Instructions: .github/instructions/bash.instructions.md
