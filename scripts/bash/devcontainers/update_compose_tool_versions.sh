#!/usr/bin/env bash
# Use the environment's bash interpreter for portability.

# --- Description ---
# Updates x-defaults.services.build.args.tool-versions in devcontainer compose.yml based on .env.tool-versions file
# ---
# devcontainer用compose.ymlのx-defaults.services.build.args.tool-versionsを.env.tool-versionsを元に更新する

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
source "$(dirname "${BASH_SOURCE[0]}")/../lib/validations.sh"

# --- Constants ---
readonly TOOL_VERSIONS_ENV_FILE="./.env.tool-versions"
readonly COMPOSE_FILE="./.devcontainer/common/compose.yml"

update_compose_tool_versions() {
  # Updates compose.yml tool-versions from .env.tool-versions file
  # ---
  # Arguments: None
  # ---
  # Returns: 0 on success
  # ---
  # Errors:
  #   - 1 if .env.tool-versions file not found
  #   - 1 if compose.yml file not found
  #   - 2 if yq command fails

  # Extract keys from .env.tool-versions file
  keys=()
  while IFS= read -r line; do
    if [[ ${line} =~ ^export[[:space:]]+([^=]+)= ]]; then
      keys+=("${BASH_REMATCH[1]}")
    fi
  done < "${TOOL_VERSIONS_ENV_FILE}"

  # Prepare yq arguments
  build_args_yq=""
  for key in "${keys[@]}"; do
    if [[ -n "${build_args_yq}" ]]; then
      build_args_yq+=", "
    fi
    build_args_yq+="\"${key}\": \"\${${key}}\""
  done

  keys_yq="[$(printf "\"%s\"," "${keys[@]}" | sed 's/,$//')]"

  yq_args="
    .x-defaults.services.build.args.tool-versions |= . + { ${build_args_yq} }
    | .x-defaults.services.build.args.tool-versions |= pick(${keys_yq})
    | .x-defaults.services.build.args.tool-versions[] |= . style=\"double\"
    | (... | select(tag == \"!!merge\")) tag = \"\"
  "

  log::debug "yq args: ${yq_args}"

  # Update compose.yml file
  if ! yq -i "${yq_args}" "${COMPOSE_FILE}"; then
    log::error "Failed to update ${COMPOSE_FILE} with yq"
    exit 2
  fi
}

main() {
  # Check required binaries
  validations::check_required_bins "yq"
  
  # Check required files exist
  validations::check_required_files "${TOOL_VERSIONS_ENV_FILE}" "${COMPOSE_FILE}"
  
  log::info "Updating x-defaults.services.build.args.tool-versions in ${COMPOSE_FILE} based on ${TOOL_VERSIONS_ENV_FILE}"
  
  update_compose_tool_versions
  
  log::info "Update completed successfully"
}

# Execute main function when shell runs script directly (not sourced)
# coverage-ignore-begin
if [[ "${BASH_SOURCE[0]}" == "${0}" ]]; then
  main
fi
# coverage-ignore-end

# Contains AI-generated edits. Instructions: .github/instructions/bash.instructions.md
