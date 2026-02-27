#!/usr/bin/env bash
# Use the environment's bash interpreter for portability.

# --- Description ---
# Updates a GitHub PR description with a badge with a link to the GitHub Actions Job Summary.
# ---
# GitHub PRの本文にGitHub Actions Job Summaryのリンク付きbadgeを追加または更新する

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
#   GITHUB_OWNER: GitHub Organization or User name
#   GITHUB_REPO_NAME: GitHub Repository name
#   GITHUB_RUN_ID: ID of the current workflow run
#   GITHUB_WORKFLOW: Name of the current workflow
#   PR_NUMBER: Number of the PR to update
#   PR_BODY: Content of the PR body
#   GH_TOKEN: GitHub token for authentication
# ---
# Optional environment variables:
#   DEBUG_MODE: Enable debug mode (default: false)
# ---
# Example E2E testing commands:
#
# NOTE:
# - Assumes GH_TOKEN is already set from sourcing .env file, etc.
# - Assumes commands are run from the root of the repository
#
# export DEBUG_MODE="true"
# export GITHUB_OWNER="my-org"
# export GITHUB_REPO_NAME="project-a"
# export GITHUB_RUN_ID="1234567890"
# export GITHUB_WORKFLOW="test workflow"
# export PR_NUMBER="42"
# export PR_BODY="# Description"
# bash ./scripts/bash/github/workflows/pr_body_add_job_summary_badge.sh
# ---
# refs:
# - Docs:
#   - shields.io: Static Badge
#     - https://shields.io/badges
#   - GitHub API: Update a pull request
#     - https://docs.github.com/en/rest/pulls/pulls?apiVersion=2022-11-28#update-a-pull-request

# --- Source shared functions ---
# shellcheck source=scripts/bash/lib/log.sh
source "$(dirname "${BASH_SOURCE[0]}")/../../lib/log.sh"
# shellcheck source=scripts/bash/lib/validations.sh
source "$(dirname "${BASH_SOURCE[0]}")/../../lib/validations.sh"
# shellcheck source=scripts/bash/lib/badge.sh
source "$(dirname "${BASH_SOURCE[0]}")/../../lib/badge.sh"

create_github_actions_job_summary_badge() {
  # Creates a linked badge for GitHub Actions Job Summary
  # ---
  # Arguments:
  #   $1: GitHub owner (organization or user name)
  #   $2: GitHub repository name
  #   $3: GitHub run ID
  #   $4: GitHub workflow name
  # ---
  # Returns:
  #   Linked badge markdown (printed to stdout)
  # ---
  # Errors:
  #   None

  declare -r owner="${1}"
  declare -r repo="${2}"
  declare -r run_id="${3}"
  declare -r workflow="${4}"

  # Construct the summary URL
  declare -r summary_url="https://github.com/${owner}/${repo}/actions/runs/${run_id}"

  # Create the static badge
  local static_badge
  static_badge="$(badge::create_static_badge "Job Summary" "${workflow}" "blue")"

  # Add link to the badge
  local linked_static_badge
  linked_static_badge="[${static_badge}](${summary_url})"

  echo "${linked_static_badge}"
}

generate_pr_body() {
  # Updates PR body with Job Summary badge or adds it if it doesn't exist
  # ---
  # Arguments:
  #   $1: Content to add to PR body (badge markdown)
  #   $2: Workflow name
  #   $3: Current PR body content
  # ---
  # Returns:
  #   Updated PR body with badge added or replaced (printed to stdout)
  # ---
  # Errors:
  #   None

  declare -r content_to_add="${1}"
  declare -r workflow_name="${2}"
  declare -r current_body="${3}"

  declare -r badge_right="$(badge::serialize_badge_content "${workflow_name}")"

  if [[ "${current_body}" == *"${badge_right}"* ]]; then
    log::debug "Existing badge found for workflow ${workflow_name}, replacing it"
    echo "${current_body//*${badge_right}*/${content_to_add}}"
  else
    log::debug "No existing badge found for workflow ${workflow_name}, appending new badge"
    echo "${current_body}"$'\n\n'"${content_to_add}"
  fi
}

update_pr() {
  # Updates PR with the new content
  # ---
  # Arguments:
  #   $1: PR number
  #   $2: Updated PR body content
  # ---
  # Returns:
  #   0 on success
  # ---
  # Errors:
  #   exit 2 if gh pr edit fails

  declare -r pr_number="${1}"
  declare -r body="${2}"

  if ! gh pr edit "${pr_number}" --body "${body}"; then
    log::error "Failed to update PR #${pr_number}"
    exit 2
  fi
}

main() {
  validations::check_required_vars "GITHUB_OWNER" "GITHUB_REPO_NAME" "GITHUB_RUN_ID" "GITHUB_WORKFLOW" "PR_NUMBER" "PR_BODY" "GH_TOKEN"
  validations::check_required_bins "gh"

  log::info "Updating PR #${PR_NUMBER:?}'s body in ${GITHUB_OWNER:?}/${GITHUB_REPO_NAME:?} with a badge for the Job Summary of workflow '${GITHUB_WORKFLOW:?}'..."

  declare -r badge="$(create_github_actions_job_summary_badge "${GITHUB_OWNER:?}" "${GITHUB_REPO_NAME:?}" "${GITHUB_RUN_ID:?}" "${GITHUB_WORKFLOW:?}")"

  log::debug "Badge generated: ${badge}"

  declare -r updated_body="$(generate_pr_body "${badge}" "${GITHUB_WORKFLOW}" "${PR_BODY:?}")"

  log::debug "Updated PR body content:"
  log::debug "${updated_body}"

  log::info "Making REST API request to update PR #${PR_NUMBER:?}..."

  update_pr "${PR_NUMBER}" "${updated_body}"

  log::info "Updated PR #${PR_NUMBER}'s body successfully"
}

# Execute main function when shell runs script directly (not sourced)
# coverage-ignore-begin
if [[ "${BASH_SOURCE[0]}" == "${0}" ]]; then
  main
fi
# coverage-ignore-end

# Contains AI-generated edits. Instructions: .github/instructions/bash.instructions.md
