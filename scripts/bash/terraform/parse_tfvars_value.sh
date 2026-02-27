#!/usr/bin/env bash
# Use the environment's bash interpreter for portability.

# --- Description ---
# Extracts a specific key's value from a .tfvars (HCL) file using hcledit and outputs it to stdout
# ---
# hcleditを使用して.tfvars (HCL) ファイルから指定されたキーの値を抽出し、標準出力に出力する
# terragruntのrun_cmd + trimspaceで使用することを想定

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

# --- Source shared functions ---
source "$(dirname "${BASH_SOURCE[0]}")/../lib/log.sh"

# ---
# Arguments:
#   $1: Path to the .tfvars file to parse
#   $2: HCL query for the key to extract (e.g., "common.github.org")
# ---
# Output:
#   The value of the specified key to stdout (unquoted)
#   Exits with error if file does not exist or key is not found
# ---
# Requirements:
#   - hcledit (https://github.com/minamijoyo/hcledit) must be installed and accessible
# ---
# Example usage:
#   ./scripts/bash/terraform/parse_tfvars_value.sh /path/to/local.repository.auto.tfvars common.github.org
#   # => kazuki0924-my-test-org
#
#   # In terragrunt:
#   # trimspace(run_cmd("--terragrunt-quiet",
#   #   "${get_repo_root()}/scripts/bash/terraform/parse_tfvars_value.sh",
#   #   "${get_original_terragrunt_dir()}/local.repository.auto.tfvars",
#   #   "common.github.org"
#   # ))

parse_tfvars_value() {
	# Extracts a key's value from a .tfvars file using hcledit
	# ---
	# Arguments:
	#   $1: Path to the .tfvars file
	#   $2: HCL query for the key (dot-separated path, e.g., "common.github.org")
	# ---
	# Returns:
	#   0 on success (prints the value to stdout)
	# ---
	# Errors:
	#   exit 1 if the file does not exist
	#   exit 1 if hcledit is not installed
	#   exit 1 if the key is not found in the file

	declare -r tfvars_file="${1}"
	declare -r query="${2}"

	if [[ ! -f "${tfvars_file}" ]]; then
		log::error "File not found: ${tfvars_file}"
		exit 1
	fi

	if ! command -v hcledit &>/dev/null; then
		log::error "hcledit is not installed. See: https://github.com/minamijoyo/hcledit"
		exit 1
	fi

	declare value
	if ! value=$(hcledit read "${query}" "${tfvars_file}" 2>/dev/null); then
		log::error "Key '${query}' not found in ${tfvars_file}"
		exit 1
	fi

	if [[ -z "${value}" ]]; then
		log::error "Key '${query}' not found in ${tfvars_file}"
		exit 1
	fi

	printf '%s' "${value}"
}

main() {
	declare -r tfvars_file="${1:?'File path is required'}"
	declare -r query="${2:?'HCL query is required'}"

	parse_tfvars_value "${tfvars_file}" "${query}"
}

# Execute main function when shell runs script directly (not sourced)
if [[ "${BASH_SOURCE[0]}" == "${0}" ]]; then
	main "${@}"
fi
