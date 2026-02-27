#!/usr/bin/env bash
# Use the environment's bash interpreter for portability.

# --- Description ---
# Shared dotenv related functions for managing .env files
# ---
# .envファイル管理のための共有dotenv関連関数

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

# --- Source dependencies ---
source "$(dirname "${BASH_SOURCE[0]}")/log.sh"

# ---
# Shared dotenv related functions ---
# ---

dotenv::dotenv_set_or_replace_variables() {
  # Sets or replaces environment variables in the .env file at the project root.
  # ---
  # Arguments:
  #   $@: List of KEY=VALUE pairs to add or update
  # ---
  # Returns:
  #   0 on success; exits 1 on error

  declare -r pairs=("${@}")
  local pair key value

  if [[ "${#pairs[@]}" -eq 0 ]]; then
    log::error "dotenv::dotenv_set_or_replace_variables requires at least one KEY=VALUE argument"
    exit 1
  fi

  declare -r env_file="${PROJECT_ROOT:?}/.env"

  # Create .env file if it doesn't exist
  if [[ ! -f "${env_file}" ]]; then
    touch "${env_file}"
    log::info "Created ${env_file}"
  fi

  for pair in "${pairs[@]}"; do
    # Split into key and value
    key="${pair%%=*}"
    value="${pair#*=}"

    if grep -qE "^(export[[:space:]]+)?${key}=" "${env_file}"; then
      # Replace existing entry (with or without export)
      sed -i -E "s|^(export[[:space:]]+)?${key}=.*|export ${key}=\"${value}\"|" "${env_file}"
      log::info "Updated ${key} in ${env_file}"
    else
      # Append new entry with export prefix
      echo "export ${key}=\"${value}\"" >> "${env_file}"
      log::info "Added ${key} to ${env_file}"
    fi
  done
}
