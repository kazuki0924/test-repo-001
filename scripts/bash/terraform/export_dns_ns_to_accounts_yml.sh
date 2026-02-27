#!/usr/bin/env bash
# Use the environment's bash interpreter for portability.

# --- Description ---
# Exports Route 53 subdomain NS records from terraform output to accounts.yml under aws.dns
# ---
# terraform outputからRoute 53サブドメインのNSレコードを取得し、accounts.ymlのaws.dnsセクションに書き出す
# platformアカウントのdns_root moduleがsubdomain_delegationsのname_serversを自動解決する際に使用する
# プロジェクト単位でネストされた構造で書き出す(例: dns.project-a.dev)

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
#   $2: Project name (e.g., "project-a")
#   $3: Subdomain prefix (e.g., "dev", "stg")
# ---
# Example usage:
#   ./scripts/bash/terraform/export_dns_ns_to_accounts_yml.sh /path/to/repo/root project-a dev

# --- Source shared functions ---
source "$(dirname "${BASH_SOURCE[0]}")/../lib/log.sh"
source "$(dirname "${BASH_SOURCE[0]}")/../lib/validations.sh"

fetch_name_servers() {
  # Fetches the route53_name_servers output from terraform as JSON array
  # ---
  # Arguments:
  #   None
  # ---
  # Returns:
  #   0 on success (prints JSON array to stdout)
  #   1 if the output is not available

  local name_servers_json
  name_servers_json="$(terragrunt output -json route53_name_servers 2>/dev/null)" || return 1

  if [[ -z "${name_servers_json}" || "${name_servers_json}" == "[]" || "${name_servers_json}" == "null" ]]; then
    return 1
  fi

  echo "${name_servers_json}"
}

merge_dns_to_accounts_yml() {
  # Merges a subdomain's NS records into the aws.dns section of accounts.yml
  # Preserves existing content (accounts, other dns entries) and adds/updates the specified subdomain
  # DNS records are nested under project name (e.g., aws.dns.project-a.dev)
  # ---
  # Arguments:
  #   $1: Path to accounts.yml
  #   $2: Project name (e.g., "project-a")
  #   $3: Subdomain prefix (e.g., "dev")
  #   $4: JSON array of name servers
  # ---
  # Returns:
  #   0 on success

  declare -r output_file="${1}"
  declare -r project_name="${2}"
  declare -r subdomain_prefix="${3}"
  declare -r name_servers_json="${4}"

  if [[ ! -f "${output_file}" ]]; then
    log::error "accounts.yml not found at ${output_file}. Run the org module first."
    exit 1
  fi

  # Use yq to set the name_servers at the correct nested path
  # env() in yq parses the JSON array from the environment variable
  # DNS records are nested under project name: aws.dns.{project}.{env}
  NAME_SERVERS="${name_servers_json}" \
    yq -i "
      .aws.dns.\"${project_name}\".\"${subdomain_prefix}\".name_servers = (env(NAME_SERVERS) | sort)
      | .aws.dns.\"${project_name}\".\"${subdomain_prefix}\".name_servers[] style=\"double\"
    " "${output_file}"

  log::info "Exported DNS NS records for '${project_name}/${subdomain_prefix}' to ${output_file}"
}

main() {
  declare -r repo_root="${1:?Repository root path is required}"
  declare -r project_name="${2:?Project name is required (e.g., project-a)}"
  declare -r subdomain_prefix="${3:?Subdomain prefix is required (e.g., dev, stg)}"
  declare -r output_file="${repo_root}/accounts.yml"

  validations::check_required_bins "terragrunt" "yq"

  log::info "Fetching NS records for subdomain '${project_name}/${subdomain_prefix}' from terraform output..."

  local name_servers_json
  if ! name_servers_json="$(fetch_name_servers)"; then
    log::warn "Skipped: NS records not available"
    exit 0
  fi

  log::info "NS records found"
  log::debug::beautify_json "${name_servers_json}"

  merge_dns_to_accounts_yml "${output_file}" "${project_name}" "${subdomain_prefix}" "${name_servers_json}"
}

# Execute main function when shell runs script directly (not sourced)
# coverage-ignore-begin
if [[ "${BASH_SOURCE[0]}" == "${0}" ]]; then
  main "${@}"
fi
# coverage-ignore-end
