#!/usr/bin/env bash
# Use the environment's bash interpreter for portability.

# --- Description ---
# Extracts owner and repository name from ${{ github.repository }} context
# ---
# ${{ github.repository }}コンテキストからオーナー名とrepository名を抽出する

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
#   OWNER_REPO: github.repository context(in the format "owner/repo")
# Returns:
#   0 on success
# Sets:
#   GH_ORG (GITHUB_ENV)
#   GH_REPO_NAME (GITHUB_ENV)
# Errors:
#  exit 1 if OWNER_REPO is not set

# Check required environment variables
if [[ -z "${OWNER_REPO:-}" ]]; then
  echo "::error::Error: OWNER_REPO environment variable is required" >&2
  exit 1
fi

# Extract owner and repo names
GH_ORG="${OWNER_REPO%%/*}"
readonly GH_ORG
GH_REPO_NAME="${OWNER_REPO#*/}"
readonly GH_REPO_NAME

# Set output environment variables
echo "GH_ORG=${GH_ORG}" >> "${GITHUB_ENV:?}"
echo "GH_REPO_NAME=${GH_REPO_NAME}" >> "${GITHUB_ENV:?}"

echo "Extracted owner '${GH_ORG}' and repo '${GH_REPO_NAME}' from '${OWNER_REPO}'"
