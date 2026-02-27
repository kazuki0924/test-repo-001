#!/usr/bin/env bash
# Use the environment's bash interpreter for portability.

# --- Description ---
# Updates .tflint.hcl configuration file with version values from .env.tool-versions
# ---
# .env.tool-versionsから取得したバージョン値.tflint.hclの設定を更新する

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
# Environment variables required:
#   TFLINT_VERSION: Version of TFLint to set in the configuration
#   TFLINT_RULESET_AWS_VERSION: Version of AWS ruleset to set in the configuration
# ---
# Note: These environment variables are sourced from .env.tool-versions
# ---
# Example usage:
# ./scripts/bash/terraform/update_tflint_config.sh
# ---
# refs:
# - hcledit: https://github.com/minamijoyo/hcledit

# --- Source shared functions ---
source "$(dirname "${BASH_SOURCE[0]}")/../lib/log.sh"
source "$(dirname "${BASH_SOURCE[0]}")/../lib/validations.sh"

update_tflint_config() {
  # Updates TFLint configuration files with specified version values
  # ---
  # Arguments:
  #   (function uses environment variables directly)
  # ---
  # Returns:
  #   0 on success
  # ---
  # Errors:
  #   2 if hcledit command fails

  declare -r config_file=".tflint.hcl"

  # Update tflint required_version
  log::debug "Running: hcledit update 'tflint.required_version' '${TFLINT_VERSION:?}' '${config_file}'"
  if ! hcledit update 'tflint.required_version' "${TFLINT_VERSION:?}" "${config_file}"; then
    log::error "Failed to update tflint required_version in ${config_file}"
    exit 2
  fi

  # Update aws plugin version
  log::debug "Running: hcledit update 'plugin.aws.version' '${TFLINT_RULESET_AWS_VERSION:?}' '${config_file}'"
  if ! hcledit update 'plugin.aws.version' "${TFLINT_RULESET_AWS_VERSION:?}" "${config_file}"; then
    log::error "Failed to update AWS ruleset version in ${config_file}"
    exit 2
  fi
}

main() {
  validations::check_required_bins "hcledit"
  validations::check_required_files ".env.tool-versions" ".tflint.hcl"

  log::info "Sourcing tool versions from .env.tool-versions"
  source ".env.tool-versions"

  validations::check_required_vars "TFLINT_VERSION" "TFLINT_RULESET_AWS_VERSION"

  log::info "TFLINT_VERSION env var found: ${TFLINT_VERSION:?}"
  log::info "TFLINT_RULESET_AWS_VERSION env var found: ${TFLINT_RULESET_AWS_VERSION:?}"

  log::info "Updating TFLint configuration..."
  update_tflint_config
  log::info "Successfully updated .tflint.hcl with tflint version ${TFLINT_VERSION} and AWS ruleset version ${TFLINT_RULESET_AWS_VERSION}"
}

# Execute main function when shell runs script directly (not sourced)
# coverage-ignore-begin
if [[ "${BASH_SOURCE[0]}" == "${0}" ]]; then
  main
fi
# coverage-ignore-end

# Contains AI-generated edits. Instructions: .github/instructions/bash.instructions.md
