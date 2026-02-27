#!/usr/bin/env bash
# Use the environment's bash interpreter for portability.

# --- Description ---
# Decrypts a SOPS-encrypted YAML file and outputs a JSON object to stdout
# ---
# SOPSで暗号化されたYAMLファイルを復号し、JSONオブジェクトを標準出力に出力する
# terragruntのrun_cmd + jsondecodeで使用することを想定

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
#   $1: Path to the SOPS-encrypted YAML file to decrypt and parse
# ---
# Output:
#   JSON object to stdout (e.g., {"KEY1": "value1", "KEY2": "value2"})
#   Outputs {} if file does not exist or is empty
# ---
# Example usage:
#   ./scripts/bash/terraform/parse_sops_yaml_to_json.sh /path/to/secrets.github-actions.sops.yml
#
#   # In terragrunt:
#   # jsondecode(run_cmd("--terragrunt-quiet", "bash", "-c",
#   #   "'${get_repo_root()}/scripts/bash/terraform/parse_sops_yaml_to_json.sh' '${get_repo_root()}/secrets.github-actions.sops.yml'"
#   # ))

parse_sops_yaml_to_json() {
  # Decrypts a SOPS-encrypted YAML file and outputs a JSON object
  # ---
  # Arguments:
  #   $1: Path to the SOPS-encrypted YAML file
  # ---
  # Returns:
  #   0 on success (prints JSON object to stdout)
  # ---
  # Output format:
  #   {"KEY1": "value1", "KEY2": "value2"}
  #   {} if file does not exist or sops decrypt fails
  # ---
  # Requirements:
  #   - sops (https://github.com/getsops/sops) must be installed and accessible
  #   - Appropriate KMS/PGP/age keys must be configured for decryption

  declare -r sops_file="${1}"

  if [[ ! -f "${sops_file}" ]]; then
    echo '{}'
    return 0
  fi

  # Decrypt SOPS-encrypted YAML and output as JSON
  # sops --decrypt --output-type json decrypts and converts to JSON in one step
  if ! sops --decrypt --output-type json "${sops_file}" 2>/dev/null; then
    log::warn "Failed to decrypt SOPS file: ${sops_file}" >&2
    echo '{}'
    return 0
  fi
}

main() {
  declare -r sops_file="${1:?'File path is required'}"

  parse_sops_yaml_to_json "${sops_file}"
}

# Execute main function when shell runs script directly (not sourced)
if [[ "${BASH_SOURCE[0]}" == "${0}" ]]; then
  main "${@}"
fi
