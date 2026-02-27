#!/usr/bin/env bash
# Use the environment's bash interpreter for portability.

# --- Description ---
# Exports AWS Organizations account IDs, console login URL, and switch role URLs from terraform output to accounts.yml
# ---
# terraform outputからAWS OrganizationsのアカウントID、コンソールログインURL、スイッチロールURLを取得し、accounts.ymlに書き出す
# platformアカウント等、他のAWSアカウントからアカウントIDを参照する際に使用する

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
#   $2: Management account ID (obtained via AWS CLI in terragrunt.hcl)
# ---
# Example usage:
#   ./scripts/bash/terraform/export_accounts_yml.sh /path/to/repo/root 123456789012

# --- Source shared functions ---
source "$(dirname "${BASH_SOURCE[0]}")/../lib/log.sh"
source "$(dirname "${BASH_SOURCE[0]}")/../lib/validations.sh"

fetch_account_ids() {
  # Fetches the account_ids output from terraform as JSON
  # ---
  # Arguments:
  #   None
  # ---
  # Returns:
  #   0 on success (prints JSON to stdout)
  #   1 if the output is not available

  local account_ids_json
  account_ids_json="$(terragrunt output -json account_ids 2>/dev/null)" || return 1

  if [[ -z "${account_ids_json}" || "${account_ids_json}" == "{}" || "${account_ids_json}" == "null" ]]; then
    return 1
  fi

  echo "${account_ids_json}"
}

fetch_terraform_output() {
  # Fetches a terraform output value as a raw string
  # ---
  # Arguments:
  #   $1: Output name
  # ---
  # Returns:
  #   0 on success (prints value to stdout)
  #   1 if the output is not available

  local output_name="${1}"
  local output_value
  output_value="$(terragrunt output -raw "${output_name}" 2>/dev/null)" || return 1

  if [[ -z "${output_value}" || "${output_value}" == "null" ]]; then
    return 1
  fi

  echo "${output_value}"
}

fetch_terraform_output_json() {
  # Fetches a terraform output value as JSON
  # ---
  # Arguments:
  #   $1: Output name
  # ---
  # Returns:
  #   0 on success (prints JSON to stdout)
  #   1 if the output is not available

  local output_name="${1}"
  local output_json
  output_json="$(terragrunt output -json "${output_name}" 2>/dev/null)" || return 1

  if [[ -z "${output_json}" || "${output_json}" == "{}" || "${output_json}" == "null" ]]; then
    return 1
  fi

  echo "${output_json}"
}

extract_dns_json() {
  # Extracts the aws.dns section from an existing accounts.yml file as JSON
  # Used to preserve DNS NS records when the accounts section is rewritten by the org module
  # dns_delegated moduleのexport_dns_ns_to_accounts_yml.shで書き込まれたdnsセクションを保持するために使用
  # ---
  # Arguments:
  #   $1: Path to accounts.yml
  # ---
  # Returns:
  #   0 on success (prints JSON to stdout)
  #   1 if no dns section exists (prints nothing)

  declare -r input_file="${1}"

  if [[ ! -f "${input_file}" ]]; then
    return 1
  fi

  local dns_json
  dns_json="$(yq -o=json '.aws.dns' "${input_file}")"

  if [[ "${dns_json}" == "null" || -z "${dns_json}" ]]; then
    return 1
  fi

  echo "${dns_json}"
}

write_accounts_yml() {
  # Writes per-account objects (id, switch_role_url/console_login_url) to accounts.yml in YAML format
  # All AWS-related data is nested under the "aws" key to allow other providers (slack, github, newrelic, etc.)
  # Preserves existing aws.dns section (written by dns_delegated module's export_dns_ns_to_accounts_yml.sh)
  # ---
  # Arguments:
  #   $1: Path to accounts.yml
  #   $2: Management account ID
  #   $3: JSON string of member account IDs (name_short => account_id)
  #   $4: IAM account alias for management account (optional, can be empty)
  #   $5: Console login URL for management account (optional, can be empty)
  #   $6: JSON string of switch role URLs (name_short => URL) (optional, can be empty)
  #   $7: IAM admin user name for management account (optional, can be empty)
  # ---
  # Returns:
  #   0 on success

  declare -r output_file="${1}"
  declare -r management_account_id="${2}"
  declare -r account_ids_json="${3}"
  declare -r iam_account_alias="${4:-}"
  declare -r console_login_url="${5:-}"
  declare -r switch_role_urls_json="${6:-}"
  declare -r iam_admin_user_name="${7:-}"

  # Preserve existing dns section as JSON before overwriting
  # dns_delegated moduleで書き込まれたNSレコードを復元するために、既存のdnsセクションを保持する
  local existing_dns_json=""
  existing_dns_json="$(extract_dns_json "${output_file}")" || true

  # Build the complete JSON structure with jq, then convert to YAML with yq
  # jq builds the flat account map (JSON→JSON), yq handles YAML output
  # Output:
  #   # This file is auto-generated by terraform apply (management/org module).
  #   # Do not edit manually.
  #   aws:
  #     accounts:
  #       management:
  #         id: "999888777666"
  #         alias: "my-company-management"
  #         iam_username: "aws-admin"
  #         console_login_url: "https://..."
  #       project-a-dev:
  #         id: "123456789012"
  #         switch_role_url: "https://..."
  #       project-a-stg:
  #         id: "234567890123"
  #         switch_role_url: "https://..."
  #     dns:                              # (preserved from previous run)
  #       project-a:
  #         dev:
  #           name_servers:
  #             - "ns-xxx.awsdns-xx.org"

  # Build management account object as JSON
  local mgmt_json
  mgmt_json="$(jq -n \
    --arg id "${management_account_id}" \
    --arg alias "${iam_account_alias}" \
    --arg url "${console_login_url}" \
    --arg user "${iam_admin_user_name}" \
    '{id: $id}
     + (if $alias != "" then {alias: $alias} else {} end)
     + (if $user != "" then {iam_username: $user} else {} end)
     + (if $url != "" then {console_login_url: $url} else {} end)')"

  # Build the flat account structure as JSON
  # All accounts are keyed by name_short (e.g., platform, project-a-dev)
  local accounts_json
  if [[ -n "${switch_role_urls_json}" ]]; then
    accounts_json="$(echo "${account_ids_json}" | jq \
      --argjson urls "${switch_role_urls_json}" \
      --argjson mgmt "${mgmt_json}" '
        {aws: {accounts: (
          {management: $mgmt} +
          ([to_entries[] | sort_by(.key)] |
            map({(.key): ({id: .value} + (if $urls[.key] then {switch_role_url: $urls[.key]} else {} end))}) |
            add // {})
        )}}')"
  else
    accounts_json="$(echo "${account_ids_json}" | jq \
      --argjson mgmt "${mgmt_json}" '
        {aws: {accounts: (
          {management: $mgmt} +
          ([to_entries[] | sort_by(.key)] |
            map({(.key): {id: .value}}) |
            add // {})
        )}}')"
  fi

  # Convert JSON to YAML with yq, applying double-quote style to all string values
  echo "${accounts_json}" | yq -P '(.. | select(tag == "!!str")) style="double"' > "${output_file}"

  # Restore existing dns section using env() to pass the JSON data
  # dns_delegated moduleで書き込まれたNSレコードを復元する
  if [[ -n "${existing_dns_json}" ]]; then
    DNS_DATA="${existing_dns_json}" yq -i '
      .aws.dns = env(DNS_DATA)
      | (.. | select(tag == "!!str")) style="double"
    ' "${output_file}"
  fi

  # Add header comment
  yq -i '. head_comment = "This file is auto-generated by terraform apply (management/org module).\nDo not edit manually."' "${output_file}"

  log::info "Exported account IDs to ${output_file}"
}

main() {
  declare -r repo_root="${1:?Repository root path is required}"
  declare -r management_account_id="${2:?Management account ID is required}"
  declare -r output_file="${repo_root}/accounts.yml"

  validations::check_required_bins "terragrunt" "jq" "yq"

  log::info "Fetching account IDs from terraform output..."

  local account_ids_json
  if ! account_ids_json="$(fetch_account_ids)"; then
    log::warn "Skipped: account IDs not available"
    exit 0
  fi

  log::info "Account IDs found"
  log::debug::beautify_json "${account_ids_json}"

  local iam_account_alias=""
  if iam_account_alias="$(fetch_terraform_output "iam_account_alias")"; then
    log::info "IAM account alias found: ${iam_account_alias}"
  else
    log::warn "IAM account alias not available"
    iam_account_alias=""
  fi

  local console_login_url=""
  if console_login_url="$(fetch_terraform_output "console_login_url")"; then
    log::info "Console login URL found: ${console_login_url}"
  else
    log::warn "Console login URL not available"
    console_login_url=""
  fi

  local iam_admin_user_name=""
  if iam_admin_user_name="$(fetch_terraform_output "iam_admin_user_name")"; then
    log::info "IAM admin user name found: ${iam_admin_user_name}"
  else
    log::warn "IAM admin user name not available"
    iam_admin_user_name=""
  fi

  local switch_role_urls_json=""
  if switch_role_urls_json="$(fetch_terraform_output_json "switch_role_urls")"; then
    log::info "Switch role URLs found"
    log::debug::beautify_json "${switch_role_urls_json}"
  else
    log::warn "Switch role URLs not available"
    switch_role_urls_json=""
  fi

  write_accounts_yml "${output_file}" "${management_account_id}" "${account_ids_json}" "${iam_account_alias}" "${console_login_url}" "${switch_role_urls_json}" "${iam_admin_user_name}"
}

# Execute main function when shell runs script directly (not sourced)
# coverage-ignore-begin
if [[ "${BASH_SOURCE[0]}" == "${0}" ]]; then
  main "${@}"
fi
# coverage-ignore-end
