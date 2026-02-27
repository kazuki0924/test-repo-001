#!/usr/bin/env bash
# Use the environment's bash interpreter for portability.

# --- Description ---
# Checks if any of the provided strings contain Japanese characters and sets GITHUB_OUTPUT variable
# ---
# 提供された文字列のいずれかに日本語文字が含まれているかをチェックし、GITHUB_OUTPUTに変数を設定する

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

# Arguments:
#   $@: The strings to check for Japanese characters
# Returns:
#   0 on success
# Sets:
#   string_contains_japanese (GITHUB_OUTPUT) - "true" or "false"
# Errors:
#   exit 1 if no string arguments are provided

export LC_ALL="ja_JP.UTF-8" # Set locale to Japanese UTF-8

# Check for required arguments
if [[ ${#} -eq 0 ]]; then
  echo "::error::Error: Missing required string argument(s)" >&2
  echo "Usage: ${0} <string1> [string2 ...]" >&2
  exit 1
fi

contains_japanese=false

for text_arg in "${@}"; do
  # Remove all alphanumeric characters, punctuation, and whitespace using parameter expansion
  # This approach avoids spawning subprocesses
  echo "Checking text argument: '${text_arg}'"

  # stripping of non-Japanese characters
  stripped_text="${text_arg//[[:ascii:]]/}"

  echo "Stripped text: '${stripped_text}'"

  # Determine if the current text argument contains Japanese characters
  if [[ "${#stripped_text}" -gt 0 ]]; then
    contains_japanese=true
    break # Found Japanese characters in one of the arguments, no need to check further
  fi
done

if [[ "${contains_japanese}" == "true" ]]; then
  echo "string_contains_japanese=true" >> "${GITHUB_OUTPUT:?}"
  echo "One or more provided strings contain Japanese characters."
else
  echo "string_contains_japanese=false" >> "${GITHUB_OUTPUT:?}"
  echo "None of the provided strings contain Japanese characters."
fi
