#!/usr/bin/env bash
# Use the environment's bash interpreter for portability.

# --- Description ---
# Highly opinionated helm template formatter
# ---
# Helm templateを独自の要件でフォーマットする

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

# Array to track temporary files for cleanup
declare -a TEMP_FILES=()

# Environment variables required: None
# ---
# Optional environment variables:
#   DEBUG_MODE: Enable debug mode (default: false)
# ---
# Example E2E testing commands:
#
# export DEBUG_MODE="true"
# bash ./scripts/bash/k8s/helmfmt.sh ingress.yaml
# ---
# Implementation details:
# - Creates temporary files during processing (.gotmpl, .linemap, .gotmpl.tmp, .tmp)
# - All temporary files are tracked and automatically cleaned up on script exit
# ---
# refs:
# - prettier-plugin-go-template: https://www.npmjs.com/package/prettier-plugin-go-template

# --- Source shared functions ---
source "$(dirname "${BASH_SOURCE[0]}")/../lib/log.sh"
source "$(dirname "${BASH_SOURCE[0]}")/../lib/validations.sh"

extract_helm_template_directives() {
  # Extracts Helm template directives from a Helm template file
  # ---
  # Arguments:
  #   $1: Path to the YAML file
  #   $2: Path to the output .gotmpl file
  #   $3: Path to the line mapping file
  # ---
  # Returns:
  #   None, writes to the output file and mapping file

  declare -r input_file="${1}"
  declare -r output_file="${2}"
  declare -r line_map_file="${3}"

  log::debug "Creating template file: ${output_file}"

  # Create a temporary file for content only
  local content_file="${output_file}.tmp"

  # Track temporary file for cleanup
  TEMP_FILES+=("${content_file}")

  # Extract lines with line numbers and content that start with {{ with optional whitespace
  grep -n -E '^\s*{{' "${input_file}" > "${line_map_file}" || true

  # Extract just the content part for formatting
  grep -E '^\s*{{' "${input_file}" > "${content_file}" || true

  # Copy content to the output file - this file will be formatted by prettier
  # The output_file should contain ONLY content without line numbers
  cp "${content_file}" "${output_file}"

  # Format the output file with prettier
  prettier -w "${output_file}" &> /dev/null || true

  declare -r output=$(< "${output_file}")

  if [[ -z "${output}" ]]; then
    log::debug "No Helm template directives found in ${input_file}"
  else
    log::debug "Helm template directives extracted to ${output_file}"
    log::debug "${output}"
  fi
}

helm_template_format_yaml() {
  # Formats the YAML part of the Helm template
  # ---
  # Arguments:
  #   $1: Path to the YAML file
  # ---
  # Returns:
  #   None, modifies the file in place

  declare -r yaml_file="${1}"

  log::debug "Formatting YAML: ${yaml_file}"

  # Replace `{{` with `# {{` to temporarily make it a valid YAML file
  local content
  content=$(< "${yaml_file}")
  echo "${content//{{/# {{}" > "${yaml_file}"

  # Format with eslint
  eslint --fix "${yaml_file}" &> /dev/null || true

  # Replace `# {{` back to `{{`
  content=$(< "${yaml_file}")
  echo "${content//# {{/{{}" > "${yaml_file}"

  log::debug "YAML formatted: ${yaml_file}"
}

merge_templates() {
  # Merges the template directives back into the formatted YAML file
  # ---
  # Arguments:
  #   $1: Path to the YAML file
  #   $2: Path to the formatted template file
  #   $3: Path to the line mapping file
  # ---
  # Returns:
  #   None, modifies the YAML file in place

  declare -r yaml_file="${1}"
  declare -r template_file="${2}"
  declare -r line_map_file="${3}"

  log::debug "Merging templates into YAML: ${yaml_file}"

  # Create a temporary file for the result
  local temp_file="${yaml_file}.tmp"

  # Track temporary file for cleanup
  TEMP_FILES+=("${temp_file}")

  cp "${yaml_file}" "${temp_file}"

  # If template file doesn't exist or is empty, nothing to merge
  if [[ ! -s "${template_file}" ]]; then
    log::debug "No template lines to merge"
    return 0
  fi

  # Get the formatted template content
  mapfile -t formatted_lines < "${template_file}"

  # Check if we have a line mapping file
  if [[ ! -s "${line_map_file}" ]]; then
    log::debug "No line mapping information available"
    return 0
  fi

  # Extract line numbers from the mapping file
  mapfile -t line_mappings < "${line_map_file}"

  # Process each formatted template line and insert at the appropriate line number
  for i in "${!formatted_lines[@]}"; do
    # Skip if we run out of line mappings
    if [[ ${i} -ge ${#line_mappings[@]} ]]; then
      break
    fi

    # Get the line number from the line mapping
    line_num=$(echo "${line_mappings[${i}]}" | cut -d ':' -f 1)

    # Get the formatted content
    content="${formatted_lines[${i}]}"

    # Skip empty lines
    if [[ -z "${content}" ]]; then
      continue
    fi

    # Escape forward slashes and ampersands for sed
    escaped_content=$(printf '%s\n' "${content}" | sed 's/[\/&]/\\&/g')

    # Replace the specific line in the temporary file
    sed -i "${line_num}s/.*/${escaped_content}/" "${temp_file}"
  done

  # Replace the original file with the temporary one
  mv "${temp_file}" "${yaml_file}"

  log::debug "Templates merged into YAML"
}

format_helm_yaml() {
  # Main formatting function for a single file
  # ---
  # Arguments:
  #   $1: Path to the YAML file to format

  declare -r file_path="${1}"

  log::info "Processing Helm file: ${file_path}"

  # Create template file paths
  local template_file="${file_path}.gotmpl"
  local line_map_file="${file_path}.linemap"

  # Track temporary files for cleanup
  TEMP_FILES+=("${template_file}" "${line_map_file}")

  # Extract Helm template lines into .gotmpl file with line numbers
  extract_helm_template_directives "${file_path}" "${template_file}" "${line_map_file}"

  # Format the YAML part of the Helm template
  helm_template_format_yaml "${file_path}"

  # Merge the template directives back into the YAML file
  merge_templates "${file_path}" "${template_file}" "${line_map_file}"

  log::info "Helm file formatted successfully: ${file_path}"
}

main() {
  if [[ ${#} -eq 0 ]]; then
    log::error "Usage: $(basename "${0}") <file.yaml> [file2.yaml ...]"
    exit 1
  fi

  # Check for required binaries
  validations::check_required_bins "prettier" "eslint"

  # Process each file
  for file in "${@}"; do
    format_helm_yaml "${file}"
  done
}

# Execute main function when shell runs script directly (not sourced)
# coverage-ignore-begin
if [[ "${BASH_SOURCE[0]}" == "${0}" ]]; then
  clean_up() {
    log::debug "Cleaning up temporary files"
    # Remove all tracked temporary files
    for tmp_file in "${TEMP_FILES[@]}"; do
      if [[ -f "${tmp_file}" ]]; then
        rm -f "${tmp_file}"
        log::debug "Removed temporary file: ${tmp_file}"
      fi
    done
  }

  # Set up trap to clean temporary files on exit
  trap clean_up EXIT

  main "${@}"
fi
# coverage-ignore-end

# Contains AI-generated edits. Instructions: .github/instructions/bash.instructions.md
