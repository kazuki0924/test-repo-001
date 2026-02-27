#!/usr/bin/env bash
# Use the environment's bash interpreter for portability.

# --- Description ---
# Manages CRUD operations for GitHub Issue Types in a GitHub Organization
# ---
# GitHub Organization内のGitHub Issue TypeをCRUD操作する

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

usage() {
  # Displays the help message

  cat << EOF
Usage:
  $(basename "${0}") <command> [options]

Example usage:
  $(basename "${0}") create -o my-org -n "Icebox" -d "A Icebox issue type" -c "BLUE"
  $(basename "${0}") update -o my-org -n "Icebox" -d "Updated Icebox issue type" -c "GREEN"
  $(basename "${0}") delete -o my-org -n "Icebox"

Commands:
  create    Create a new GitHub Issue Type
  update    Update an existing GitHub Issue Type
  delete    Delete an existing GitHub Issue Type
  help      Show this help message

Options:
  -o, --org GH_ORG                          GitHub Organization name
  -n, --name ISSUE_TYPE_NAME                Name of the GitHub Issue Type
  -d, --description ISSUE_TYPE_DESCRIPTION  Description of the GitHub Issue Type (required for create/update)
  -c, --color ISSUE_TYPE_COLOR              Color of the GitHub Issue Type (required for create/update).
                                            Note: Use the color name in uppercase (e.g., "BLUE", "GREEN")
  -h, --help                                Show this help message and exit


Environment variables required:
  GH_TOKEN:                GitHub token for authentication (always required)

Optional environment variables (alternative to options):
  GH_ORG:                  GitHub Organization name
  ISSUE_TYPE_NAME:         Name of the GitHub Issue Type
  ISSUE_TYPE_DESCRIPTION:  Description of the GitHub Issue Type (required for create/update)
  ISSUE_TYPE_COLOR:        Color of the GitHub Issue Type (required for create/update)
EOF
}

# Example E2E testing commands:
#
# NOTE:
# - Assumes GH_TOKEN is already set from sourcing .env file, etc.
# - Assumes commands are run from the root of the repository
#
# ---
# create
# ---
# export GH_ORG="my-org"
# export ISSUE_TYPE_NAME="Hoge"
# export ISSUE_TYPE_DESCRIPTION="A Hoge issue type"
# export ISSUE_TYPE_COLOR="BLUE"
# bash ./scripts/bash/github/workflows/orgs_crud_issue_type.sh create
#
# ---
# update
# ---
# export GH_ORG="my-org"
# export ISSUE_TYPE_NAME="Hoge"
# export ISSUE_TYPE_DESCRIPTION="Updated Hoge issue type"
# export ISSUE_TYPE_COLOR="GREEN"
# bash ./scripts/bash/github/workflows/orgs_crud_issue_type.sh update
#
# ---
# delete
# ---
# export GH_ORG="my-org"
# export ISSUE_TYPE_NAME="Hoge"
# bash ./scripts/bash/github/workflows/orgs_crud_issue_type.sh delete
# ---
# refs:
# - GitHub API:
#   - createIssueType
#     - https://docs.github.com/en/graphql/reference/mutations#createissuetype
#   - updateIssueType
#     - https://docs.github.com/en/graphql/reference/mutations#updateissuetype
#   - deleteIssueType
#     - https://docs.github.com/en/graphql/reference/mutations#deleteissuetype
#   - IssueTypeColor
#     - https://docs.github.com/en/graphql/reference/enums#issuetypecolor

# --- Source shared functions ---
source "$(dirname "${BASH_SOURCE[0]}")/../../lib/log.sh"
source "$(dirname "${BASH_SOURCE[0]}")/../../lib/validations.sh"

# Globals
GQL_DIR="$(dirname "${BASH_SOURCE[0]}")/graphql"

parse_args() {
  # Parses command line arguments and sets corresponding environment variables
  # ---
  # Arguments
  # $@: All command line arguments
  # ---
  # Returns
  # Command to execute (create, update, delete)
  # 0 if showing the help message
  # ---
  # Errors
  # exit 1 if command is unknown
  # exit 1 if option is unknown
  # show usage and exit 1 if no arguments exist

  declare -r command="${1}"
  shift || true

  # Parse command
  case "${command}" in
    create | update | delete)
      : # Valid command, continue
      ;;
    help | -h | --help)
      usage
      exit 0
      ;;
    *)
      log::error "Unknown command '${command}'"
      usage
      exit 1
      ;;
  esac

  # Parse options
  while [[ ${#} -gt 0 ]]; do
    case "${1}" in
      -o | --org)
        GH_ORG="${2}"
        shift 2
        ;;
      -n | --name)
        ISSUE_TYPE_NAME="${2}"
        shift 2
        ;;
      -d | --description)
        ISSUE_TYPE_DESCRIPTION="${2}"
        shift 2
        ;;
      -c | --color)
        ISSUE_TYPE_COLOR="${2}"
        shift 2
        ;;
      -h | --help)
        usage
        exit 0
        ;;
      *)
        log::error "Unknown option '${1}'"
        usage
        exit 1
        ;;
    esac
  done

  # Return which command to run
  echo "${command}"
}

check_issue_type_exists() {
  # Checks if a GitHub Issue Type already exists in the GitHub Organization and returns its ID
  # ---
  # Arguments:
  #   ${1}: Organization name
  #   ${2}: GitHub Issue Type name
  # ---
  # Returns:
  #   GitHub Issue Type ID as string (printed to stdout) if the GitHub Issue Type exists
  #   0 if the GitHub Issue Type does not exist
  # ---
  # Errors:
  #   exit 2 if gh api graphql fails
  #   exit 2 if jq fails

  declare -r org_name="${1}"
  declare -r issue_type_name="${2}"

  declare -r gql_file="issue_type/get_issue_type.graphql"

  local issue_types
  # !WARNING: kcov stops working if lines inside command substitutions are split
  if ! issue_types=$(gh api graphql --paginate --slurp -F query="@${GQL_DIR}/${gql_file}" -F login="${org_name}"); then
    log::error "${gql_file} API Request failed:"
    log::debug::beautify_json "${issue_types}"
    exit 2
  fi

  log::debug "${gql_file} API Response:"
  log::debug::beautify_json "${issue_types}"

  declare -r jq_filter_issue_type_name="[.[].data.organization.issueTypes.nodes[] | select(.name == \"${issue_type_name}\")][0]"

  # Extract the issue type from the response
  local issue_type
  if ! issue_type=$(echo "${issue_types}" | jq -r "${jq_filter_issue_type_name}"); then
    log::error "Failed to parse ${gql_file} API Response with jq"
    exit 2
  fi

  # If issue type was found
  if [[ -n "${issue_type}" && "${issue_type}" != "null" ]]; then
    local issue_id
    if ! issue_id="$(echo "${issue_type}" | jq -r '.id')"; then
      log::error "Failed to extract Issue ID from ${gql_file} API Response with jq"
      exit 2
    fi

    # Return the ID
    if [[ -n "${issue_id}" ]]; then
      echo "${issue_id}"
    fi
  fi
}

create_issue_type() {
  # Creates a new GitHub Issue Type in the GitHub Organization
  # ---
  # Arguments:
  #   ${1}: Organization name
  #   ${2}: GitHub Issue Type name
  #   ${3}: GitHub Issue Type description
  #   ${4}: GitHub Issue Type color
  # ---
  # Returns:
  #   0 on success
  # ---
  # Errors:
  #   exit 2 if gh api graphql fails
  #   exit 2 if jq fails

  declare -r org_name="${1}"
  declare -r issue_type_name="${2}"
  declare -r issue_type_description="${3}"
  declare -r issue_type_color="${4}"

  local owner_id
  if ! owner_id=$(gh api "orgs/${org_name}" --jq .node_id); then
    log::error "gh api orgs/${org_name} Request failed"
    exit 2
  fi

  declare -r gql_file="issue_type/create_issue_type.graphql"

  local created_issue_type
  # !WARNING: kcov stops working if lines inside command substitutions are split
  if ! created_issue_type="$(gh api graphql -F query="@${GQL_DIR}/${gql_file}" -F "ownerId=${owner_id}" -F "name=${issue_type_name}" -F "description=${issue_type_description}" -F "color=${issue_type_color}" -F "isEnabled=true")"; then
    log::error "${gql_file} API Request failed:"
    log::debug::beautify_json "${created_issue_type}"
    exit 2
  fi

  log::debug "${gql_file} API Response:"
  log::debug::beautify_json "${created_issue_type}"
}

update_issue_type() {
  # Updates an existing GitHub Issue Type in the GitHub Organization
  # ---
  # Arguments:
  #   ${1}: GitHub Issue Type ID
  #   ${2}: GitHub Issue Type description
  #   ${3}: GitHub Issue Type color
  #   ${4}: GitHub Issue Type name
  # ---
  # Returns:
  #   0 on success
  # ---
  # Errors:
  #   exit 2 if gh api graphql fails
  #   exit 2 if jq fails

  declare -r issue_type_id="${1}"
  declare -r issue_type_description="${2}"
  declare -r issue_type_color="${3}"
  declare -r issue_type_name="${4}"

  declare -r gql_file="issue_type/update_issue_type.graphql"

  local updated_issue_type
  # !WARNING: kcov stops working if lines inside command substitutions are split
  if ! updated_issue_type="$(gh api graphql -F query="@${GQL_DIR}/${gql_file}" -F "issueTypeId=${issue_type_id}" -F "description=${issue_type_description}" -F "color=${issue_type_color}" -F "isEnabled=true")"; then
    log::error "${gql_file} API Request failed:"
    log::debug::beautify_json "${updated_issue_type}"
    exit 2
  fi

  log::debug "${gql_file} API Response:"
  log::debug::beautify_json "${updated_issue_type}"
}

delete_issue_type() {
  # Deletes an GitHub Issue Type from the GitHub Organization
  # ---
  # Arguments:
  #   ${1}: GitHub Issue Type ID
  #   ${2}: GitHub Issue Type name
  # ---
  # Returns:
  #   0 on success
  # ---
  # Errors:
  #   exit 2 if gh api graphql fails
  #   exit 2 if jq fails

  declare -r issue_type_id="${1}"
  declare -r issue_type_name="${2}"

  declare -r gql_file="issue_type/delete_issue_type.graphql"

  local deleted_issue_type
  # !WARNING: kcov stops working if lines inside command substitutions are split
  if ! deleted_issue_type="$(gh api graphql -F query="@${GQL_DIR}/${gql_file}" -F "issueTypeId=${issue_type_id}")"; then
    log::error "${gql_file} API Request failed:"
    log::debug::beautify_json "${deleted_issue_type}"
    exit 2
  fi

  log::debug "${gql_file} API Response:"
  log::debug::beautify_json "${deleted_issue_type}"
}

check_required_vars_by_command() {
  # Handles the logic for checking required options and variables
  # ---
  # Arguments:
  #   ${1}: Command to execute (create, update, delete)
  # ---
  # Returns:
  #   0 on success
  # ---
  # Errors:
  #   exit 1 if unknown command are provided
  #   exit 1 if any variables are missing

  declare -r command="${1}"

  # Define common required variables for all commands
  declare -r common_required_vars=("GH_ORG" "ISSUE_TYPE_NAME" "GH_TOKEN")
  local command_specific_vars=()

  # Add command-specific required variables
  case "${command}" in
    create | update)
      command_specific_vars=("ISSUE_TYPE_DESCRIPTION" "ISSUE_TYPE_COLOR")
      ;;
    delete)
      # No additional variables needed for delete
      ;;
    *)
      log::error "Unknown command '${command}'"
      usage
      exit 1
      ;;
  esac

  # Combine common and command-specific variables
  declare -r vars_to_check=("${common_required_vars[@]}" "${command_specific_vars[@]}")

  # Use the shared function to check required variables
  validations::check_required_vars "${vars_to_check[@]}"
}

main() {
  validations::check_required_bins "gh" "jq"

  # Show help if no arguments provided
  if [[ ${#} -eq 0 ]]; then
    log::error "No arguments provided"
    usage
    exit 1
  fi

  # Parse command line arguments and get the command
  declare -r command="$(parse_args "${@}")"

  # Check if any variables are missing
  check_required_vars_by_command "${command}"

  # Execute the appropriate command
  # shellcheck disable=SC2249
  # !WARNING adding (* to avoid shellcheck error will cause unreachable code for kcov
  case "${command}" in
    create)
      log::info "Creating GitHub Issue Type '${ISSUE_TYPE_NAME}' in '${GH_ORG}'..."
      log::info "Checking if GitHub Issue Type '${ISSUE_TYPE_NAME}' already exists in '${GH_ORG}'..."

      local issue_type_id
      issue_type_id="$(check_issue_type_exists "${GH_ORG}" "${ISSUE_TYPE_NAME}")"
      # Check if it's a valid issue type ID (should be 20 chars long and start with "IT_")
      if [[ -n "${issue_type_id}" ]]; then
        log::info "GitHub Issue Type '${ISSUE_TYPE_NAME}' already exists with ID: ${issue_type_id} in '${GH_ORG}'"
        log::warn "Skipping creation..."
        exit 0
      else
        log::info "GitHub Issue Type '${ISSUE_TYPE_NAME}' not found"
      fi

      log::info "Making GraphQL API request for creating GitHub Issue Type '${ISSUE_TYPE_NAME}' in '${GH_ORG}'..."

      create_issue_type "${GH_ORG}" "${ISSUE_TYPE_NAME}" "${ISSUE_TYPE_DESCRIPTION}" "${ISSUE_TYPE_COLOR}"

      log::info "GitHub Issue Type '${ISSUE_TYPE_NAME}' created successfully"
      ;;
    update)
      log::info "Updating GitHub Issue Type '${ISSUE_TYPE_NAME}' in '${GH_ORG}'..."
      log::info "Checking if GitHub Issue Type '${ISSUE_TYPE_NAME}' exists in '${GH_ORG}'..."

      local issue_type_id
      issue_type_id="$(check_issue_type_exists "${GH_ORG}" "${ISSUE_TYPE_NAME}")"
      if [[ -n "${issue_type_id}" ]]; then
        log::info "GitHub Issue Type '${ISSUE_TYPE_NAME}' exists with ID: ${issue_type_id} in '${GH_ORG}'"
      else
        log::error "GitHub Issue Type '${ISSUE_TYPE_NAME}' not found"
        log::warn "Aborting update..."
        exit 1
      fi

      log::info "Making GraphQL API request for updating GitHub Issue Type '${ISSUE_TYPE_NAME}' in '${GH_ORG}'..."

      update_issue_type "${issue_type_id}" "${ISSUE_TYPE_DESCRIPTION}" "${ISSUE_TYPE_COLOR}" "${ISSUE_TYPE_NAME}"

      log::info "GitHub Issue Type '${ISSUE_TYPE_NAME}' updated successfully"
      ;;
    delete)
      log::info "Deleting GitHub Issue Type '${ISSUE_TYPE_NAME}' from '${GH_ORG}'..."
      log::info "Checking if GitHub Issue Type '${ISSUE_TYPE_NAME}' exists in '${GH_ORG}'..."

      local issue_type_id
      issue_type_id="$(check_issue_type_exists "${GH_ORG}" "${ISSUE_TYPE_NAME}")"
      if [[ -n "${issue_type_id}" ]]; then
        log::info "GitHub Issue Type '${ISSUE_TYPE_NAME}' exists with ID: ${issue_type_id} in '${GH_ORG}'"
      else
        log::error "GitHub Issue Type '${ISSUE_TYPE_NAME}' not found"
        log::warn "Aborting deletion..."
        exit 1
      fi

      log::info "Making GraphQL API request for deleting GitHub Issue Type '${ISSUE_TYPE_NAME}' in '${GH_ORG}'..."

      delete_issue_type "${issue_type_id}" "${ISSUE_TYPE_NAME}"

      log::info "GitHub Issue Type '${ISSUE_TYPE_NAME}' deleted successfully"
      ;;
  esac
}

# Execute main function when shell runs script directly (not sourced)
# coverage-ignore-begin
if [[ "${BASH_SOURCE[0]}" == "${0}" ]]; then
  main "${@}"
fi
# coverage-ignore-end
