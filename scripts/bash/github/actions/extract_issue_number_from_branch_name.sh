#!/usr/bin/env bash
# Use the environment's bash interpreter for portability.

# --- Description ---
# Extracts a GitHub Issue number from a branch name
# ---
# ブランチ名からGitHub Issue番号を抽出する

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
#   BRANCH_NAME: Name of the branch
# Returns:
#   0 on success
# Sets:
#   ISSUE_NUMBER (GITHUB_ENV)
# Errors:
#  exit 1 if BRANCH_NAME is not set
#  exit 1 if no issue number is found in the branch name

# Globals
readonly PATTERN="issue-([0-9]+)"

# Check required environment variables
if [[ -z "${BRANCH_NAME:-}" ]]; then
  echo "::error::Error: BRANCH_NAME environment variable is required" >&2
  exit 1
fi

# Extract GitHub Issue number
if [[ "${BRANCH_NAME}" =~ ${PATTERN} ]]; then
  ISSUE_NUMBER="${BASH_REMATCH[1]}"
  echo "ISSUE_NUMBER=${ISSUE_NUMBER}" >> "${GITHUB_ENV:?}"
  echo "GitHub Issue number ${ISSUE_NUMBER} extracted from branch name '${BRANCH_NAME}'"
else
  echo "::error::Error: No GitHub Issue number found in branch name '${BRANCH_NAME}'" >&2
  echo "::warning::Warning: Branch names should follow the pattern '<type>/issue-NUMBER/<scope>-<description>'" >&2
  exit 1
fi
