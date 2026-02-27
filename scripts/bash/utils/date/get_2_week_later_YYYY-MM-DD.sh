#!/usr/bin/env bash
# Use the environment's bash interpreter for portability.

# --- Description ---
# Outputs a date that is 2 weeks later from today in YYYY-MM-DD format
# ---
# 今日から2週間後の日付をYYYY-MM-DD形式で出力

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

# Environment variables optional:
#   BASE_DATE: Date to calculate from (YYYY-MM-DD format, defaults to today)
# Returns:
#   0 on success
#   Outputs the date 2 weeks later in YYYY-MM-DD format to stdout
# Errors:
#   exit 1 if BASE_DATE is provided but invalid format
#   exit 1 if date command fails

# Validate BASE_DATE format if provided
if [[ -n "${BASE_DATE:-}" ]]; then
  if ! [[ "${BASE_DATE}" =~ ^[0-9]{4}-[0-9]{2}-[0-9]{2}$ ]]; then
    echo "Error: BASE_DATE '${BASE_DATE}' is not in YYYY-MM-DD format" >&2
    exit 1
  fi

  # Validate that the date is actually valid
  if ! date -d "${BASE_DATE}" &> /dev/null; then
    echo "Error: BASE_DATE '${BASE_DATE}' is not a valid date" >&2
    exit 1
  fi

  readonly base_date="${BASE_DATE}"
else
  declare today
  if ! today=$(date +%Y-%m-%d); then
    echo "Error: Failed to get current date" >&2
    exit 1
  fi
  readonly base_date="${today}"
fi

# Calculate 2 weeks later (14 days)
if ! two_weeks_later=$(date -d "${base_date} + 14 days" +%Y-%m-%d); then
  echo "Error: Failed to calculate date 2 weeks later from '${base_date}'" >&2
  exit 1
fi

echo "${two_weeks_later}"
