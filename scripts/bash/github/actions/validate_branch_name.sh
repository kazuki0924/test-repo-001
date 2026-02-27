#!/usr/bin/env bash
# Use the environment's bash interpreter for portability.

# --- Description ---
# Validates a branch name if it follows the project's branch naming convention
# ---
# ブランチ名が命名規則に従っているかを検証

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
#   0 on success (valid branch name)
# Errors:
#   exit 1 if BRANCH_NAME is not set
#   exit 1 if the branch name does not follow our naming convention
#   exit 1 if the branch name does not have a valid prefix

# Check required environment variables
if [[ -z "${BRANCH_NAME:-}" ]]; then
  echo "::error::Error: BRANCH_NAME environment variable is required" >&2
  exit 1
fi

# Validate branch name format
if ! [[ "${BRANCH_NAME}" =~ ^[^/]+/issue-[0-9]+/[^/]+$ ]]; then
  echo "::error::Error: Branch name '${BRANCH_NAME}' doesn't follow our naming convention" >&2
  echo "::warning::Warning: Branch names should follow the pattern '<type>/issue-<Issue Number>/<scope>-<description>'" >&2
  exit 1
fi

# Extract the prefix from the branch name
readonly prefix="${BRANCH_NAME%%/*}"

# coverage-ignore-begin
readonly valid_prefixes=(
  "feat"
  "fix"
  "docs"
  "perf"
  "refactor"
  "ci"
  "build"
  "test"
  "style"
  "chore"
  "revert"
)
# coverage-ignore-end

# Validate branch prefix
if [[ ! " ${valid_prefixes[*]} " =~ ${prefix} ]]; then
  echo "::error::Error: Invalid branch prefix: '${prefix}'" >&2
  echo "::warning::Warning: Branch names must start with one of the following prefixes: ${valid_prefixes[*]}" >&2
  exit 1
fi

echo "Branch name '${BRANCH_NAME}' is valid"
