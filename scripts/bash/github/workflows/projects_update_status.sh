#!/usr/bin/env bash
# Use the environment's bash interpreter for portability.

# --- Description ---
# Updates the Status Field of an GitHub Project Item that's linked to an GitHub Issue
# ---
# GitHub Issueに紐付くGitHub Project ItemのStatus Fieldを更新する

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

# Environment variables required:
#   GH_ORG: GitHub Organization
#   GH_REPO_NAME: GitHub Repository name
#   ISSUE_NUMBER: Target GitHub Issue number
#   PROJECT_ITEM_STATUS: New status value for the GitHub Project Item
#   GH_TOKEN: GitHub token for authentication
# ---
# Optional environment variables:
#   DEBUG_MODE: Enable debug mode (default: false)
# ---
# Example E2E testing commands:
#
# NOTE:
# - Assumes GH_TOKEN is already set from sourcing .env file, etc.
# - Assumes commands are run from the root of the repository
#
# export DEBUG_MODE="true"
# export GH_ORG="my-org"
# export GH_REPO_NAME="project-a"
# export ISSUE_NUMBER=101
# export PROJECT_ITEM_STATUS="In Progress"
# bash ./scripts/bash/github/workflows/projects_update_status.sh
# ---
# refs:
# - Docs:
#   - GitHub: Automating Projects using Actions
#     - https://docs.github.com/en/issues/planning-and-tracking-with-projects/automating-your-project/automating-projects-using-actions
#   - gh: api
#     - https://cli.github.com/manual/gh_api

# --- Source shared functions ---
source "$(dirname "${BASH_SOURCE[0]}")/../../lib/log.sh"
source "$(dirname "${BASH_SOURCE[0]}")/../../lib/validations.sh"

# Globals
GQL_DIR="$(dirname "${BASH_SOURCE[0]}")/graphql"

get_project_id_and_project_item_id() {
  # Gets the first GitHub Project ID and GitHub Project Item ID linked to an GitHub Issue
  # ---
  # Arguments:
  #   $1: GitHub owner
  #   $2: GitHub repository name
  #   $3: GitHub Issue number
  # ---
  # Returns:
  #   New-line delimited project_id and project_item_id (printed to stdout)
  #   Format: "<<project_id>>\n<<project_item_id>>"
  # ---
  # Errors:
  #   exit 2 if gh api graphql fails
  #   exit 2 if jq fails
  #   exit 1 if no GitHub Project that is open was found
  #   exit 1 if no Project ID was found
  #   exit 1 if no Item ID was found

  declare -r owner="${1}"
  declare -r repo="${2}"
  declare -r issue_num="${3}"

  declare -r gql_file="project/get_project_items.graphql"

  local items
  # !WARNING: kcov stops working if lines inside command substitutions are split
  if ! items=$(gh api graphql --paginate --slurp -F query="@${GQL_DIR}/${gql_file}" -F owner="${owner}" -F repo="${repo}" -F issueNumber="${issue_num}"); then
    log::error "${gql_file} API Request failed:"
    log::debug::beautify_json "${items}"
    exit 2
  fi

  log::debug "${gql_file} API Response:"
  log::debug::beautify_json "${items}"

  jq_filter_first_opened_projects='[.[].data.repository.issue.projectItems.nodes[] | select(.project.closed == false)][0]'

  # Find the first open project node
  local project_node
  if ! project_node=$(echo "${items}" | jq -r "${jq_filter_first_opened_projects}"); then
    log::error "Failed to parse ${gql_file} API Response with jq"
    exit 2
  fi

  # If no project node found
  if [[ -z "${project_node}" || "${project_node}" == "null" ]]; then
    log::error "No open GitHub Project found linked to GitHub Issue #${issue_num}"
    exit 1
  fi

  # Extract both IDs

  # Extract project ID
  local project_id
  if ! project_id=$(echo "${project_node}" | jq -r '.project.id'); then
    log::error "Failed to extract Project ID from ${gql_file} API Response with jq"
    exit 2
  fi

  # Extract project item ID
  local project_item_id
  if ! project_item_id=$(echo "${project_node}" | jq -r '.id'); then
    log::error "Failed to extract Project Item ID from ${gql_file} API Response with jq"
    exit 2
  fi

  # If Debug mode
  if [[ -n "${DEBUG_MODE:-false}" ]]; then
    local project_title
    if ! project_title=$(echo "${project_node}" | jq -r '.project.title'); then
      log::error "Failed to extract Project title from ${gql_file} API Response with jq"
      exit 2
    fi

    log::debug "GitHub Project title: ${project_title}"
  fi

  # Return both IDs
  echo -e "${project_id}\n${project_item_id}"
}

get_status_field_and_option_ids() {
  # Gets GitHub Project Status Field ID and GitHub Project Status Option ID
  # ---
  # Arguments:
  #   $1: GitHub Project Item ID
  #   $2: GitHub Project Status Option name to find
  # ---
  # Returns:
  #   New-line delimited Status Field ID and Status Option ID (printed to stdout)
  #   Format: "<<status_field_id>>\n<<status_option_id>>"
  # ---
  # Errors:
  #   2 if api request fails
  #   2 if jq fails
  #   1 if no Status Field ID was found
  #   1 if no Status Option ID was found

  declare -r project_item_id="${1}"
  declare -r status_name="${2}"

  declare -r gql_file="project/get_project_status.graphql"

  local fields
  # !WARNING: kcov stops working if lines inside command substitutions are split
  if ! fields=$(gh api graphql --paginate --slurp -F query="@${GQL_DIR}/${gql_file}" -F projectItemId="${project_item_id}"); then
    log::error "${gql_file} API Request failed:"
    log::debug::beautify_json "${fields}"
    exit 2
  fi

  log::debug "${gql_file} API Response:"
  log::debug::beautify_json "${fields}"

  jq_filter_status_field='.[0].data.node.project.fields.nodes[] | select(.name == "Status")'

  # Extract the Status field from the response
  local status_field
  if ! status_field=$(echo "${fields}" | jq -r "${jq_filter_status_field}"); then
    log::error "Failed to parse ${gql_file} API Response with jq"
    exit 2
  fi

  # Extract status field ID
  local status_field_id
  if ! status_field_id=$(echo "${status_field}" | jq -r '.id'); then
    log::error "Failed to extract Status Field ID from ${gql_file} API Response with jq"
    exit 2
  fi

  # Extract all available status options
  local all_options
  if ! all_options=$(echo "${status_field}" | jq -r '.options // []'); then
    log::error "Failed to extract Status Options from ${gql_file} API Response with jq"
    exit 2
  fi

  # Find the requested status option
  local status_option
  if ! status_option=$(echo "${all_options}" | jq -r ".[] | select(.name == \"${status_name}\")"); then
    log::error "Failed to extract Status Option from ${gql_file} API Response with jq"
    exit 2
  fi

  # Check if status option was found
  if [[ -z "${status_option}" || "${status_option}" == "null" ]]; then
    log::error "No Status Option found with name '${status_name}'"
    log::info "Available Status Options:"

    if ! echo "${all_options}" | jq -r '.[] | "- \(.name): \(.id)"'; then
      log::error "Failed to parse Status Options names and IDs from ${gql_file} API Response with jq"
      exit 2
    fi

    exit 1
  fi

  # Extract status option ID
  local status_option_id
  if ! status_option_id=$(echo "${status_option}" | jq -r '.id'); then
    log::error "Failed to extract Status Option ID from ${gql_file} API Response with jq"
    exit 2
  fi

  # If Debug mode
  if [[ -n "${DEBUG_MODE:-false}" ]]; then
    local status_field_name
    if ! status_field_name=$(echo "${status_field}" | jq -r '.name'); then
      log::error "Could not determine Status Field name"
    else
      log::debug "Status Field name: ${status_field_name}"
    fi
  fi

  # Return both IDs
  echo -e "${status_field_id}\n${status_option_id}"
}

update_project_item_status() {
  # Updates the Status field of a GitHub Project Item
  # ---
  # Arguments:
  #   $1: Project ID
  #   $2: Project Item ID
  #   $3: Status Field ID
  #   $4: Status Option ID
  # ---
  # Returns:
  #   0 on success
  # ---
  # Errors:
  #   2 if api request fails
  #   2 if jq fails

  declare -r project_id="${1}"
  declare -r project_item_id="${2}"
  declare -r status_field_id="${3}"
  declare -r status_option_id="${4}"

  declare -r gql_file="project/update_project_item_status.graphql"

  local updated_status
  # !WARNING: kcov stops working if lines inside command substitutions are split
  if ! updated_status=$(gh api graphql -F query="@${GQL_DIR}/${gql_file}" -F projectId="${project_id}" -F itemId="${project_item_id}" -F statusFieldId="${status_field_id}" -F statusOptionId="${status_option_id}"); then
    log::error "${gql_file} API Request failed:"
    log::debug::beautify_json "${updated_status}"
    exit 2
  fi

  log::debug "${gql_file} API Response:"
  log::debug::beautify_json "${updated_status}"
}

main() {
  validations::check_required_vars "GH_ORG" "GH_REPO_NAME" "ISSUE_NUMBER" "PROJECT_ITEM_STATUS" "GH_TOKEN"
  validations::check_required_bins "gh" "jq"

  log::info "Updating GitHub Project Item linked to GitHub Issue #${ISSUE_NUMBER:?} in ${GH_ORG:?}/${GH_REPO_NAME:?} to Status '${PROJECT_ITEM_STATUS:?}'..."
  log::info "Making GraphQL API request for fetching GitHub Project ID and GitHub Project Item ID..."

  declare -r project_id_and_project_item_id="$(get_project_id_and_project_item_id "${GH_ORG}" "${GH_REPO_NAME}" "${ISSUE_NUMBER}")"

  mapfile -t project_ids <<< "${project_id_and_project_item_id}"

  declare -r project_id="${project_ids[0]}"
  declare -r project_item_id="${project_ids[1]}"

  log::debug "GitHub Project ID: ${project_id}"
  log::debug "GitHub Project Item ID: ${project_item_id}"

  log::info "Making GraphQL API request for fetching GitHub Project Status Field ID and GitHub Project Status Option ID..."

  declare -r status_field_and_option_ids="$(get_status_field_and_option_ids "${project_item_id}" "${PROJECT_ITEM_STATUS}")"

  mapfile -t status_ids <<< "${status_field_and_option_ids}"

  declare -r status_field_id="${status_ids[0]}"
  declare -r status_option_id="${status_ids[1]}"

  log::debug "Status Field ID: ${status_field_id}"
  log::debug "Status Option ID: ${status_option_id}"

  log::info "Making GraphQL API request for updating GitHub Project Item..."

  update_project_item_status "${project_id}" "${project_item_id}" "${status_field_id}" "${status_option_id}"

  log::info "Updated GitHub Project Item that is linked to GitHub Issue #${ISSUE_NUMBER}'s Status to '${PROJECT_ITEM_STATUS}' successfully"
}

# Execute main function when shell runs script directly (not sourced)
# coverage-ignore-begin
if [[ "${BASH_SOURCE[0]}" == "${0}" ]]; then
  main
fi
# coverage-ignore-end
