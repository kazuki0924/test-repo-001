#!/usr/bin/env bash
# Use the environment's bash interpreter for portability.

# --- Description ---
# Changes the title of a Pull Request based on the branch name according to Conventional Commit format
# ---
# branch名に基づいてPRのタイトルをConventional Commitフォーマットに変更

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
#   BRANCH_NAME: The name of the branch (e.g. feat/issue-123/github-add-new-feature)
#   PR_NUMBER: The PR number to update
#   GH_TOKEN: GitHub token for authentication
# ---
# Optional environment variables:
#   DEBUG_MODE: Enable debug mode (default: false)
# ---
# Example E2E testing commands:
#
# NOTE:
# - Assumes GH_TOKEN is already set from sourcing .env file, etc.
# - Execute these commands from the root of the repository
#
# export BRANCH_NAME="feat/issue-123/github-add-new-feature"
# export PR_NUMBER=42
# bash ./scripts/bash/github/workflows/pr_change_title_using_branch_name.sh

# --- Source shared functions ---
source "$(dirname "${BASH_SOURCE[0]}")/../../lib/log.sh"
source "$(dirname "${BASH_SOURCE[0]}")/../../lib/validations.sh"

parse_branch_name_to_pr_title() {
  # Parses a branch name into a conventional commit PR title
  # ---
  # Arguments:
  #   $1: Branch name
  # ---
  # Returns:
  #   PR title as string (printed to stdout)

  declare -r branch_name="${1}"

  # Extract the prefix from the branch name
  declare -r prefix="${branch_name%%/*}"

  # Extract the scope from the branch name

  # Get the scope-description part after the first two slashes
  declare -r scope_description="${branch_name#*/*/}"

  # Extract scope (first word before dash)
  declare -r scope="${scope_description%%"-"*}"

  # Remove scope from scope_description to get the description
  local description="${scope_description#"${scope}"-}"

  # Replace hyphens with spaces for better readability
  description="${description//-/ }"

  # Create the conventional commit format title with scope
  echo "${prefix}(${scope}): ${description}"
}

update_pr_title() {
  # Updates the title of a PR using gh
  # ---
  # Arguments:
  #   $1: PR number
  #   $2: New PR title
  # ---
  # Returns:
  #   0 on success
  # ---
  # Errors:
  #   exit 2 if the PR title update fails

  declare -r pr_number="${1}"
  declare -r pr_title="${2}"

  if ! gh pr edit "${pr_number}" --title "${pr_title}"; then
    log::error "Failed to update title for PR #${pr_number}"
    exit 2
  fi
}

main() {
  validations::check_required_vars "BRANCH_NAME" "PR_NUMBER" "GH_TOKEN"
  validations::check_required_bins "gh"

  log::info "Changing PR title based on branch name: '${BRANCH_NAME:?}'"
  log::info "Parsing branch name to PR title..."

  declare -r pr_title="$(parse_branch_name_to_pr_title "${BRANCH_NAME:?}")"

  log::info "Generated PR title: '${pr_title}'"
  log::info "Updating PR #${PR_NUMBER:?}'s title..."

  update_pr_title "${PR_NUMBER}" "${pr_title}"

  log::info "Successfully updated PR #${PR_NUMBER}'s title to: '${pr_title}'"
}

# Execute main function when shell runs script directly (not sourced)
# coverage-ignore-begin
if [[ "${BASH_SOURCE[0]}" == "${0}" ]]; then
  main
fi
# coverage-ignore-end

# Contains AI-generated edits. Instructions: .github/instructions/bash.instructions.md
