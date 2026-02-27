#!/usr/bin/env bash
# Use the environment's bash interpreter for portability.

# --- Description ---
# Updates .env.sample with the SOPS KMS ARN from terragrunt output
# ---
# terragrunt outputからSOPS KMS ARNを取得し、.env.sampleを更新する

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
#   $2: (Optional) Environment name (e.g. "platform"). When "platform", also updates SOPS_PLATFORM_KMS_ARN
# ---
# Environment variables used:
#   PROJECT_ROOT: Root directory of the project (required if $1 is not provided)
# ---
# Example usage:
#   ./scripts/bash/terraform/update_env_sample_sops_kms_arn.sh
#   ./scripts/bash/terraform/update_env_sample_sops_kms_arn.sh /path/to/.env.sample
#   ./scripts/bash/terraform/update_env_sample_sops_kms_arn.sh /path/to/.env.sample platform

# --- Source shared functions ---
source "$(dirname "${BASH_SOURCE[0]}")/../lib/log.sh"
source "$(dirname "${BASH_SOURCE[0]}")/../lib/validations.sh"

fetch_sops_kms_arn() {
  # Fetches the SOPS KMS ARN from terragrunt output
  # ---
  # Arguments:
  #   None
  # ---
  # Returns:
  #   0 on success (prints the ARN to stdout)
  #   1 if the ARN is not available

  local sops_kms_arn
  sops_kms_arn="$(terragrunt output -raw sops_kms_arn 2>/dev/null)" || return 1

  if [[ -z "${sops_kms_arn}" ]]; then
    return 1
  fi

  echo "${sops_kms_arn}"
}

update_env_sample() {
  # Updates the SOPS_KMS_ARN value in .env.sample
  # ---
  # Arguments:
  #   $1: Path to .env.sample file
  #   $2: SOPS KMS ARN value
  # ---
  # Returns:
  #   0 on success
  # ---
  # Errors:
  #   exit 2 if sed command fails

  declare -r env_file="${1}"
  declare -r sops_kms_arn="${2}"

  if ! sed -i "s|^export SOPS_KMS_ARN=.*|export SOPS_KMS_ARN=\"${sops_kms_arn}\"|" "${env_file}"; then
    log::error "Failed to update SOPS_KMS_ARN in ${env_file}"
    exit 2
  fi

  log::info "Updated ${env_file} with SOPS_KMS_ARN=${sops_kms_arn}"
}

update_env_sample_platform() {
  # Updates the SOPS_PLATFORM_KMS_ARN value in .env.sample
  # ---
  # Arguments:
  #   $1: Path to .env.sample file
  #   $2: SOPS KMS ARN value
  # ---
  # Returns:
  #   0 on success
  # ---
  # Errors:
  #   exit 2 if sed command fails

  declare -r env_file="${1}"
  declare -r sops_kms_arn="${2}"

  if ! sed -i "s|^export SOPS_PLATFORM_KMS_ARN=.*|export SOPS_PLATFORM_KMS_ARN=\"${sops_kms_arn}\"|" "${env_file}"; then
    log::error "Failed to update SOPS_PLATFORM_KMS_ARN in ${env_file}"
    exit 2
  fi

  log::info "Updated ${env_file} with SOPS_PLATFORM_KMS_ARN=${sops_kms_arn}"
}

main() {
  declare -r env_file="${1:-${PROJECT_ROOT:?}/.env.sample}"
  declare -r env_name="${2:-}"

  validations::check_required_bins "terragrunt" "sed"
  validations::check_required_files "${env_file}"

  log::info "Fetching SOPS KMS ARN from terragrunt output..."

  local sops_kms_arn
  if ! sops_kms_arn="$(fetch_sops_kms_arn)"; then
    log::warn "Skipped: SOPS KMS ARN not available"
    exit 0
  fi

  log::info "SOPS KMS ARN found: ${sops_kms_arn}"
  update_env_sample "${env_file}" "${sops_kms_arn}"

  if [[ "${env_name}" == "platform" ]]; then
    update_env_sample_platform "${env_file}" "${sops_kms_arn}"
  fi
}

# Execute main function when shell runs script directly (not sourced)
# coverage-ignore-begin
if [[ "${BASH_SOURCE[0]}" == "${0}" ]]; then
  main "${@}"
fi
# coverage-ignore-end
