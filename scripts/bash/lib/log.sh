#!/usr/bin/env bash
# Use the environment's bash interpreter for portability.

# --- Description ---
# Shared logging functions for consistent log output across scripts
# ---
# スクリプト間で一貫したログ出力を行うための共有ロギング関数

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

# ---
# Shared logging functions ---
# ---

# --- Short-circuit evaluation ---
# check if the function is already defined
[[ $(type -t "log::marker" || :) == function ]] && return 0

log::marker() {
  return 0
}

# --- Globals ---
# ANSI color codes
readonly RED='\e[31m'
readonly BLUE='\e[34m'
readonly GREEN='\e[32m'
readonly YELLOW='\e[33m'
readonly RESET='\e[0m'

log::color_echo() {
  # Wraps text with ANSI color codes
  # ---
  # Arguments:
  #   $1: Color code to use
  #   $2: Text to colorize
  # ---
  # Returns:
  #   0 on success
  # ---
  # Examples:
  #   log::color_echo "${RED}" "This text will be red"

  declare -r color="${1}"
  declare -r text="${2}"

  echo -e "${color}${text}${RESET}"
}

log::info() {
  # Logs an informational message
  # ---
  # Arguments:
  #   $1: Text to log
  # ---
  # Returns:
  #   0 on success
  # ---
  # Examples:
  #   log::info "Process started successfully"

  # Skip logging if SKIP_LOG=1
  [[ "${SKIP_LOG:-0}" -eq 1 ]] && return 0

  declare -r text="${1}"

  log::color_echo "${GREEN}" "${text}" >&2
}

log::warn() {
  # Logs a warning message
  # ---
  # Arguments:
  #   $1: Text to log
  # ---
  # Returns:
  #   0 on success
  # ---
  # Examples:
  #   log::warn "Configuration file not found, using defaults"

  declare -r text="${1}"

  log::color_echo "${YELLOW}" "Warning: ${text}" >&2
}

log::error() {
  # Logs an error message
  # ---
  # Arguments:
  #   $1: Text to log
  # ---
  # Returns:
  #   0 on success
  # ---
  # Examples:
  #   log::error "Failed to connect to database"

  declare -r text="${1}"

  log::color_echo "${RED}" "Error: ${text}" >&2
}

log::debug() {
  # Logs a debug message
  # ---
  # Arguments:
  #   $1: Text to log
  # ---
  # Returns:
  #   0 on success
  # ---
  # Examples:
  #   log::debug "Debugging information"

  # Skip logging if SKIP_LOG=1
  [[ "${SKIP_LOG:-0}" -eq 1 ]] && return 0

  declare -r text="${1}"

  log::color_echo "${BLUE}" "${text}" >&2
}

log::debug::beautify_json() {
  # Formats JSON output for better readability
  # ---
  # Arguments:
  #   $1: JSON string to format
  # ---
  # Returns:
  #   0 on success
  # ---
  # Errors:
  #   exit 2 if jq fails
  # ---
  # Examples:
  #   log::debug::beautify_json '{"key":"value"}'

  # Skip logging if SKIP_LOG=1
  [[ "${SKIP_LOG:-0}" -eq 1 ]] && return 0

  declare -r input="${1}"

  local beautified
  if ! beautified="$(echo "${input}" | jq)"; then
    log::error "Failed to beautify input:"
    echo "${input}" >&2
    exit 2
  fi

  if [[ -n "${beautified}" ]]; then
    log::color_echo "${BLUE}" "${beautified}" >&2
  fi
}

log::trap_err() {
  # Error trap handler that captures error context and formats error messages
  # ---
  # Arguments:
  #   $1 - (Optional) Override file name for testing
  #   $2 - (Optional) Override line number for testing
  #   $3 - (Optional) Override command for testing
  #   $4 - (Optional) Status code (default: last command's exit status)
  # ---
  # Returns:
  #   None - outputs error information to stderr
  # ---
  # Globals Used:
  #   BASH_SOURCE - Array of source files in the call stack
  #   BASH_LINENO - Array of line numbers in the call stack
  #   BASH_COMMAND - The command that failed and triggered the trap
  #   GITHUB_ACTIONS - Environment variable indicating if running in GitHub Actions
  # ---
  # Examples:
  #   This function is not called directly but via the ERR trap

  # Allow overriding error context for testing purposes
  declare -r file="${1:-${BASH_SOURCE[1]:-unknown}}"
  declare -r line="${2:-${BASH_LINENO[0]:-0}}"
  declare -r command="${3:-${BASH_COMMAND:-unknown}}"
  declare -r status="${4:-${?}}"

  log::debug "Stack Trace: An error occurred in ${file}(${line}) executing: ${command} (status: ${status})"
}

# --- ERR trap ---
# This trap automatically calls log::trap_err whenever a command in the script fails
# The trap handler extracts error context and formats appropriate error messages
# This provides consistent error handling throughout all scripts that source this file
trap 'log::trap_err "${BASH_SOURCE[1]}" "${BASH_LINENO[0]}" "${BASH_COMMAND}" "$?"' ERR
