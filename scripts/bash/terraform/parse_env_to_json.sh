#!/usr/bin/env bash
# Use the environment's bash interpreter for portability.

# --- Description ---
# Parses a KEY=VALUE .env file and outputs a JSON object to stdout
# ---
# KEY=VALUE形式の.envファイルをパースし、JSONオブジェクトを標準出力に出力する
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
#   $1: Path to the .env file to parse
# ---
# Output:
#   JSON object to stdout (e.g., {"KEY1": "value1", "KEY2": "value2"})
#   Outputs {} if file does not exist or is empty
# ---
# Example usage:
#   ./scripts/bash/terraform/parse_env_to_json.sh /path/to/.env.github-actions-variables
#
#   # In terragrunt:
#   # jsondecode(run_cmd("--terragrunt-quiet", "bash", "-c",
#   #   "'${get_repo_root()}/scripts/bash/terraform/parse_env_to_json.sh' '${get_repo_root()}/.env.github-actions-variables'"
#   # ))

parse_env_to_json() {
  # Parses a KEY=VALUE .env file and outputs a JSON object
  # ---
  # Arguments:
  #   $1: Path to the .env file
  # ---
  # Returns:
  #   0 on success (prints JSON object to stdout)
  # ---
  # Output format:
  #   {"KEY1": "value1", "KEY2": "value2"}
  #   {} if file does not exist or contains no valid entries
  # ---
  # Supported .env format:
  #   - KEY=VALUE (standard format)
  #   - export KEY=VALUE (shell export prefix — stripped automatically)
  #   - # comment lines (ignored)
  #   - Empty lines (ignored)
  #   - Values with '=' characters (only the first '=' is used as delimiter)
  #   - Quoted values: "value" or 'value' (surrounding quotes stripped)

  declare -r env_file="${1}"

  if [[ ! -f "${env_file}" ]]; then
    echo '{}'
    return 0
  fi

  # Parse .env file to JSON object:
  # 1. Remove comment lines (lines starting with optional whitespace + #) and empty/whitespace-only lines
  # 2. Strip optional 'export ' prefix (with any leading whitespace)
  # 3. For each remaining line, split on the first '=' to extract KEY and VALUE
  # 4. Trim whitespace from KEY
  # 5. Trim whitespace and surrounding quotes (single or double) from VALUE
  # 6. Merge all key-value pairs into a single JSON object
  sed -E \
    -e '/^\s*#/d' \
    -e '/^\s*$/d' \
    -e 's/^\s*export\s+//' \
    "${env_file}" | \
  jq -Rn '
    [inputs |
      (index("=") // empty) as $eq |
      (.[0:$eq] | gsub("^\\s+|\\s+$"; "")) as $key |
      (.[$eq+1:] | gsub("^\\s+|\\s+$"; "") |
        if test("^\".*\"$") then .[1:-1]
        elif test("^'"'"'.*'"'"'$") then .[1:-1]
        else . end
      ) as $val |
      {($key): $val}
    ] | add // {}
  '
}

main() {
  declare -r env_file="${1:?'File path is required'}"

  parse_env_to_json "${env_file}"
}

# Execute main function when shell runs script directly (not sourced)
if [[ "${BASH_SOURCE[0]}" == "${0}" ]]; then
  main "${@}"
fi
