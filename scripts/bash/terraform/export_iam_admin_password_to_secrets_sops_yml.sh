#!/usr/bin/env bash
# Use the environment's bash interpreter for portability.

# --- Description ---
# Exports IAM admin user initial login password from terraform output to secrets.sops.yml
# ---
# terraform outputからIAM管理者ユーザーの初回ログインパスワードを取得し、secrets.sops.ymlに書き出す
# secrets.sops.ymlはプレーンテキストのYAMLファイルで、gitignoreされている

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
#   $1: Path to the repository root directory
# ---
# Example usage:
#   ./scripts/bash/terraform/export_iam_admin_password_to_secrets_sops_yml.sh /path/to/repo/root

# --- Source shared functions ---
source "$(dirname "${BASH_SOURCE[0]}")/../lib/log.sh"
source "$(dirname "${BASH_SOURCE[0]}")/../lib/validations.sh"

fetch_iam_admin_user_password() {
  # Fetches the iam_admin_user_password output from terraform as raw string
  # ---
  # Arguments:
  #   None
  # ---
  # Returns:
  #   0 on success (prints password to stdout)
  #   1 if the output is not available

  local password
  password="$(terragrunt output -raw iam_admin_user_password 2>/dev/null)" || return 1

  if [[ -z "${password}" || "${password}" == "null" ]]; then
    return 1
  fi

  echo "${password}"
}

write_secrets_file() {
  # Writes a key-value pair to secrets.sops.yml as plain YAML
  # ---
  # Arguments:
  #   $1: Path to the secrets file (secrets.sops.yml)
  #   $2: Key name (e.g., "IAM_ADMIN_USER_INITIAL_PASSWORD")
  #   $3: Value to set
  # ---
  # Returns:
  #   0 on success

  declare -r secrets_file="${1}"
  declare -r key_name="${2}"
  declare -r value="${3}"

  # Use strenv() to safely handle special characters in the value (e.g., passwords)
  VALUE="${value}" yq -n ".\"${key_name}\" = strenv(VALUE) | .\"${key_name}\" style=\"double\"" > "${secrets_file}"
}

main() {
  declare -r repo_root="${1:?Repository root path is required}"
  declare -r secrets_file="${repo_root}/secrets.sops.yml"
  declare -r key_name="IAM_ADMIN_USER_INITIAL_PASSWORD"

  validations::check_required_bins "terragrunt" "yq"

  log::info "Fetching IAM admin user password from terraform output..."

  local password
  if ! password="$(fetch_iam_admin_user_password)"; then
    log::warn "Skipped: IAM admin user password not available"
    exit 0
  fi

  log::info "Writing ${key_name} to ${secrets_file}..."
  write_secrets_file "${secrets_file}" "${key_name}" "${password}"
  log::info "Successfully wrote ${key_name} to ${secrets_file}"
}

# Execute main function when shell runs script directly (not sourced)
# coverage-ignore-begin
if [[ "${BASH_SOURCE[0]}" == "${0}" ]]; then
  main "${@}"
fi
# coverage-ignore-end
