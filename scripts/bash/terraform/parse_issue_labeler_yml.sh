#!/usr/bin/env bash
# Use the environment's bash interpreter for portability.

# --- Description ---
# Parses a .github/issue-labeler.yml file and outputs a JSON array of label objects to stdout
# ---
# .github/issue-labeler.ymlの全てのトップレベルキー(ラベル名)と
# 各ラベルの直前に記載された「# color: <hex>」コメントからカラーコードをパースし、
# JSON配列として標準出力に出力する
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
#   $1: Path to the issue-labeler.yml file to parse
# ---
# Output:
#   JSON array to stdout (e.g., [{"name": "root", "color": "abc123"}, ...])
#   Outputs [] if file does not exist or is empty
# ---
# Example usage:
#   ./scripts/bash/terraform/parse_issue_labeler_yml.sh /path/to/.github/issue-labeler.yml
#
#   # In terragrunt:
#   # jsondecode(run_cmd("--terragrunt-quiet", "bash", "-c",
#   #   "'${get_repo_root()}/scripts/bash/terraform/parse_issue_labeler_yml.sh' '${get_repo_root()}/.github/issue-labeler.yml'"
#   # ))

parse_issue_labeler_yml() {
  # Parses a .github/issue-labeler.yml file and outputs a JSON array of label objects
  # ---
  # Arguments:
  #   $1: Path to the issue-labeler.yml file
  # ---
  # Returns:
  #   0 on success (prints JSON array to stdout)
  # ---
  # Output format:
  #   [{"name": "root", "color": "708090"}, {"name": "adr", "color": "0075ca"}, ...]
  #   [] if file does not exist or contains no valid entries
  # ---
  # Supported issue-labeler.yml format:
  #   Each label is a top-level YAML key preceded by a "# color: <hex>" comment.
  #   Example:
  #     # color: 0075ca
  #     adr:
  #       - adr
  #       - ADR

  declare -r labeler_file="${1}"

  if [[ ! -f "${labeler_file}" ]]; then
    echo '[]'
    return 0
  fi

  # Extract label name and color pairs from the YAML file:
  # 1. Read the file line by line, tracking the most recent "# color: <hex>" comment
  # 2. When a top-level key (label name) is found, pair it with the preceding color
  # 3. Output as tab-separated name/color pairs
  # 4. jq converts the pairs into a JSON array of objects
  local current_color=""

  while IFS= read -r line; do
    # Match "# color: <hex>" comment lines
    if [[ "${line}" =~ ^#[[:space:]]*color:[[:space:]]*([a-fA-F0-9]{6})[[:space:]]*$ ]]; then
      current_color="${BASH_REMATCH[1]}"
      continue
    fi

    # Match top-level YAML keys (label names)
    if [[ "${line}" =~ ^([a-zA-Z0-9_-]+): ]]; then
      local label_name="${BASH_REMATCH[1]}"
      printf '%s\t%s\n' "${label_name}" "${current_color}"
      current_color=""
    fi
  done < "${labeler_file}" | jq -Rn '
    [inputs | split("\t") | {name: .[0], color: .[1]}]
  '
}

main() {
  declare -r labeler_file="${1:?'Path to issue-labeler.yml is required'}"

  parse_issue_labeler_yml "${labeler_file}"
}

# Execute main function when shell runs script directly (not sourced)
if [[ "${BASH_SOURCE[0]}" == "${0}" ]]; then
  main "${@}"
fi
