#!/usr/bin/env bash
# Use the environment's bash interpreter for portability.

# --- Description ---
# Updates .env.sample with the AWS SSO start URL from terragrunt output
# ---
# terragrunt outputからAWS SSO start URLを取得し、.env.sampleを更新する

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
# Arguments:
#   $1: (Optional) Path to .env.sample file. Defaults to PROJECT_ROOT/.env.sample
# ---
# Environment variables used:
#   PROJECT_ROOT: Root directory of the project (required if $1 is not provided)
# ---
# Example usage:
#   ./scripts/bash/terraform/update_env_sample_sso_url.sh
#   ./scripts/bash/terraform/update_env_sample_sso_url.sh /path/to/.env.sample

# --- Source shared functions ---
source "$(dirname "${BASH_SOURCE[0]}")/../lib/log.sh"
source "$(dirname "${BASH_SOURCE[0]}")/../lib/validations.sh"

fetch_sso_start_url() {
  # Fetches the SSO start URL from terragrunt output
  # ---
  # Arguments:
  #   None
  # ---
  # Returns:
  #   0 on success (prints the URL to stdout)
  #   1 if the URL is not available

  local sso_url
  sso_url="$(terragrunt output -raw sso_start_url 2>/dev/null)" || return 1

  if [[ -z "${sso_url}" ]]; then
    return 1
  fi

  echo "${sso_url}"
}

update_env_sample() {
  # Updates the AWS_SSO_START_URL value in .env.sample
  # ---
  # Arguments:
  #   $1: Path to .env.sample file
  #   $2: SSO start URL value
  # ---
  # Returns:
  #   0 on success
  # ---
  # Errors:
  #   exit 2 if sed command fails

  declare -r env_file="${1}"
  declare -r sso_url="${2}"

  if ! sed -i "s|^export AWS_SSO_START_URL=.*|export AWS_SSO_START_URL=\"${sso_url}\"|" "${env_file}"; then
    log::error "Failed to update AWS_SSO_START_URL in ${env_file}"
    exit 2
  fi

  log::info "Updated ${env_file} with AWS_SSO_START_URL=${sso_url}"
}

main() {
  declare -r env_file="${1:-${PROJECT_ROOT:?}/.env.sample}"

  validations::check_required_bins "terragrunt" "sed"
  validations::check_required_files "${env_file}"

  log::info "Fetching SSO start URL from terragrunt output..."

  local sso_url
  if ! sso_url="$(fetch_sso_start_url)"; then
    log::warn "Skipped: SSO start URL not available"
    exit 0
  fi

  log::info "SSO start URL found: ${sso_url}"
  update_env_sample "${env_file}" "${sso_url}"
}

# Execute main function when shell runs script directly (not sourced)
# coverage-ignore-begin
if [[ "${BASH_SOURCE[0]}" == "${0}" ]]; then
  main "${@}"
fi
# coverage-ignore-end
