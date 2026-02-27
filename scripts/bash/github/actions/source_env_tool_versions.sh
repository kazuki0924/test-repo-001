#!/usr/bin/env bash
# Use the environment's bash interpreter for portability.

# --- Description ---
# Processes .env.tool-versions file and exports variables to GitHub environment
# ---
# .env.tool-versionsファイルを読み込み、GITHUB_ENVに変数を流し込む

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

# Requirements:
#   .env.tool-versions file in the current directory
# Sets:
#   Various tool version variables to GITHUB_ENV
#     e.g. export NODE_VERSION="22.6.0", export MARKDOWNLINT_CLI2_VERSION="0.14.0"
# Errors:
#   exit 1 if .env.tool-versions file is not found
#   exit 1 if .env.tool-versions file is empty
#   exit 1 if processing the file fails

# Check if .env.tool-versions file exists
if [[ ! -f ".env.tool-versions" ]]; then
  echo "::error::Error: .env.tool-versions file not found in current directory" >&2
  exit 1
fi

# Check if .env.tool-versions file is empty
if [[ ! -s ".env.tool-versions" ]]; then
  echo "::error::Error: .env.tool-versions file is empty" >&2
  exit 1
fi

# Process .env.tool-versions and export variables to GITHUB_ENV
if ! sed 's/export \([^=]*\)="\(.*\)"/\1=\2/' .env.tool-versions >> "${GITHUB_ENV:?}"; then
  echo "::error::Error: Failed to process .env.tool-versions file" >&2
  exit 1
fi

echo "Successfully processed .env.tool-versions and exported variables to GITHUB_ENV"
