#!/usr/bin/env bash
# Use the environment's bash interpreter for portability.

# --- Description ---
# Creates a comment on a GitHub Issue with branch creation commands
# ---
# GitHub Issueにブランチ作成コマンドをコメントする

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
#   ISSUE_TYPE: GitHub Issue Type (Feature, Bug, Task, etc.)
#   ISSUE_TITLE: Title of the issue
#   ISSUE_NUMBER: Issue number
#   GH_TOKEN: GitHub token for authentication
# ---
# Example E2E testing commands:
#
# NOTE:
# - Assumes GH_TOKEN is already set from sourcing .env file, etc.
# - Execute these commands from the root of the repository
#
# export ISSUE_TYPE="Feature"
# export ISSUE_TITLE="test: issue for testing gh actions"
# export ISSUE_NUMBER=101
# bash ./scripts/bash/github/workflows/issues_comment_branch_creation_commands.sh

# --- Source shared functions ---
source "$(dirname "${BASH_SOURCE[0]}")/../../lib/log.sh"
source "$(dirname "${BASH_SOURCE[0]}")/../../lib/validations.sh"

determine_branch_prefix() {
  # Determines the branch prefix based on the GitHub Issue Type
  # ---
  # Arguments:
  #   $1: GitHub Issue Type (Feature, Bug, Task, etc.)
  # ---
  # Returns:
  #   Branch prefix as string (printed to stdout)
  # ---
  # Errors:
  #   exit 1 if the Issue Type is not supported

  declare -r issue_type="${1}"

  case "${issue_type}" in
    Bug)
      echo "fix"
      ;;
    Feature)
      echo "feat"
      ;;
    Documentation)
      echo "docs"
      ;;
    Performance)
      echo "perf"
      ;;
    Refactor)
      echo "refactor"
      ;;
    CI)
      echo "ci"
      ;;
    Build)
      echo "build"
      ;;
    Test)
      echo "test"
      ;;
    Style)
      echo "style"
      ;;
    Chore)
      echo "chore"
      ;;
    *)
      # We consider Icebox, Task, etc. to be issues that are yet to become one of the above
      log::warn "Unsupported GitHub Issue Type: ${issue_type}. Skipping Issue commenting..."
      exit 0
      ;;
  esac
}

sanitize_title() {
  # Sanitizes the GitHub Issue title for use in branch name
  # ---
  # Arguments:
  #   $1: GitHub Issue Title
  # ---
  # Returns:
  #   Sanitized title as string (printed to stdout)

  declare -r title="${1}"

  # Use parameter expansion for lowercase conversion
  local sanitized_title="${title,,}"

  # Replace non-alphanumeric characters with a dash using parameter expansion
  sanitized_title="${sanitized_title//[^a-zA-Z0-9]/-}"

  # Remove consecutive dashes using a loop with parameter expansion
  while [[ "${sanitized_title}" == *--* ]]; do
    sanitized_title="${sanitized_title//--/-}"
  done

  # Remove leading and trailing dashes using parameter expansion
  sanitized_title="${sanitized_title#-}"
  sanitized_title="${sanitized_title%-}"

  echo "${sanitized_title}"
}

create_branch_name() {
  # Creates a branch name using prefix, GitHub Issue number, and sanitized title
  # ---
  # Arguments:
  #   $1: Branch prefix
  #   $2: GitHub Issue number
  #   $3: Sanitized title
  # ---
  # Returns:
  #   Branch name as string (printed to stdout)

  declare -r prefix="${1}"
  declare -r issue_num="${2}"
  declare -r title="${3}"

  echo "${prefix}/issue-${issue_num}/${title}"
}

generate_comment_body() {
  # Creates the comment body with branch creation commands
  # ---
  # Arguments:
  #   $1: Issue number
  #   $2: Branch name
  # ---
  # Returns:
  #   Comment body as string (printed to stdout)

  declare -r issue_num="${1}"
  declare -r branch="${2}"

  cat << EOF
You can create a branch and link the branch to this issue using gh with the following command:
以下のghコマンドでブランチを作成し、このIssueにリンクすることができます:

\`\`\`bash
gh issue develop ${issue_num} --name ${branch} --checkout
\`\`\`

Or, if you prefer to create the branch manually, you can use the following commands but you must manually link the branch to this issue:
ghを使わずにブランチを作成後、手動でこのIssueにリンクする場合:
\`\`\`bash
git checkout -b ${branch}
\`\`\`
EOF
}

post_comment() {
  # Posts a comment to the GitHub Issue
  # ---
  # Arguments:
  #   $1: Issue number
  #   $2: Comment body
  # ---
  # Returns:
  #   0 on success
  # ---
  # Errors:
  #   exit 2 if the comment posting fails

  declare -r issue_num="${1}"
  declare -r body="${2}"

  if ! gh issue comment "${issue_num}" --body "${body}"; then
    log::error "Failed to comment on GitHub Issue #${issue_num}"
    exit 2
  fi
}

main() {
  validations::check_required_vars "ISSUE_TYPE" "ISSUE_TITLE" "ISSUE_NUMBER" "GH_TOKEN"
  validations::check_required_bins "gh"

  log::info "Posting branch creation commands comment to GitHub Issue #${ISSUE_NUMBER:?}..."
  log::info "Determining branch prefix based on the GitHub Issue Type: ${ISSUE_TYPE:?}..."

  declare -r branch_prefix="$(determine_branch_prefix "${ISSUE_TYPE}")"
  [[ -z "${branch_prefix}" ]] && exit 0

  log::info "Branch prefix: ${branch_prefix}"
  log::info "Sanitizing GitHub Issue title: ${ISSUE_TITLE:?}..."

  declare -r sanitized_title="$(sanitize_title "${ISSUE_TITLE}")"

  log::info "Sanitized title: ${sanitized_title}"
  log::info "Determining branch name using prefix: ${branch_prefix} and GitHub Issue number: ${ISSUE_NUMBER}..."

  declare -r branch_name="$(create_branch_name "${branch_prefix}" "${ISSUE_NUMBER}" "${sanitized_title}")"

  log::info "Branch name: ${branch_name}"
  log::info "Generating comment body for GitHub Issue #${ISSUE_NUMBER}..."

  declare -r comment_body="$(generate_comment_body "${ISSUE_NUMBER}" "${branch_name}")"

  log::info "Comment body: ${comment_body}"
  log::info "Posting comment to GitHub Issue #${ISSUE_NUMBER}..."

  post_comment "${ISSUE_NUMBER}" "${comment_body}"

  log::info "Comment posted successfully to GitHub Issue #${ISSUE_NUMBER}"
}

# Execute main function when shell runs script directly (not sourced)
# coverage-ignore-begin
if [[ "${BASH_SOURCE[0]}" == "${0}" ]]; then
  main
fi
# coverage-ignore-end

# Contains AI-generated edits.
