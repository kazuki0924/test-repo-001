#!/usr/bin/env bash
# Use the environment's bash interpreter for portability.

# --- Description ---
# Updates any Field of a GitHub Project Item that's linked to a GitHub Issue
# ---
# GitHub Issueに紐付くGitHub Project Itemの任意のFieldを更新する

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
#   PROJECT_ITEM_FIELD_NAME: Name of the field to update (e.g., "Status", "Urgency Level", "Requirements Level")
#   PROJECT_ITEM_FIELD_VALUE: New value for the GitHub Project field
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
# export PROJECT_ITEM_FIELD_NAME="Urgency"
# export PROJECT_ITEM_FIELD_VALUE="Urgent"
# bash ./scripts/bash/github/workflows/projects_update_fields.sh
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
  # Gets the first GitHub Project ID and GitHub Project Item ID linked to a GitHub Issue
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

get_field_info() {
  # Gets GitHub Project Field information and determines how to update it
  # ---
  # Arguments:
  #   $1: GitHub Project Item ID
  #   $2: GitHub Project Field name to find
  #   $3: GitHub Project Field value to set
  # ---
  # Returns:
  #   New-line delimited Field ID, Field Type, and Value ID/Value (printed to stdout)
  #   Format: "<<field_id>>\n<<field_type>>\n<<value_or_value_id>>"
  #   Where field_type can be: "single_select", "date", "iteration", "text"
  # ---
  # Errors:
  #   2 if api request fails
  #   2 if jq fails
  #   1 if no Field ID was found
  #   1 if field type is not supported
  #   1 if value is invalid for the field type

  declare -r project_item_id="${1}"
  declare -r field_name="${2}"
  declare -r field_value="${3}"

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

  jq_filter_field=".[0].data.node.project.fields.nodes[] | select(.name == \"${field_name}\")"

  # Extract the requested field from the response
  local field
  if ! field=$(echo "${fields}" | jq -r "${jq_filter_field}"); then
    log::error "Failed to parse ${gql_file} API Response with jq"
    exit 2
  fi

  # Check if field was found
  if [[ -z "${field}" || "${field}" == "null" ]]; then
    log::error "No Field found with name '${field_name}'"
    log::info "Available Fields:"

    if ! echo "${fields}" | jq -r '.[0].data.node.project.fields.nodes[] | "- \(.name): \(.id)"'; then
      log::error "Failed to parse Field names and IDs from ${gql_file} API Response with jq"
      exit 2
    fi

    exit 1
  fi

  # Extract field ID
  local field_id
  if ! field_id=$(echo "${field}" | jq -r '.id'); then
    log::error "Failed to extract Field ID from ${gql_file} API Response with jq"
    exit 2
  fi

  # Determine field type by checking field properties and structure
  local field_type
  local value_or_value_id

  # Check if field has options (single select field)
  local has_options
  if ! has_options=$(echo "${field}" | jq -r 'has("options")'); then
    log::error "Failed to check if field has options in ${gql_file} API Response with jq"
    exit 2
  fi

  # Check if field has configuration with iterations (iteration field)
  local has_iterations
  if ! has_iterations=$(echo "${field}" | jq -r 'has("configuration") and (.configuration | has("iterations"))'); then
    log::error "Failed to check if field has iterations in ${gql_file} API Response with jq"
    exit 2
  fi

  if [[ "${has_options}" == "true" ]]; then
    # Single select field (ProjectV2SingleSelectField)
    field_type="single_select"

    # Extract all available field options
    local all_options
    if ! all_options=$(echo "${field}" | jq -r '.options // []'); then
      log::error "Failed to extract Field Options from ${gql_file} API Response with jq"
      exit 2
    fi

    # Find the requested field option
    local field_option
    if ! field_option=$(echo "${all_options}" | jq -r ".[] | select(.name == \"${field_value}\")"); then
      log::error "Failed to extract Field Option from ${gql_file} API Response with jq"
      exit 2
    fi

    # Check if field option was found
    if [[ -z "${field_option}" || "${field_option}" == "null" ]]; then
      log::error "No Field Option found with name '${field_value}' for field '${field_name}'"
      log::info "Available Options for field '${field_name}':"

      if ! echo "${all_options}" | jq -r '.[] | "- \(.name): \(.id)"'; then
        log::error "Failed to parse Field Options names and IDs from ${gql_file} API Response with jq"
        exit 2
      fi

      exit 1
    fi

    # Extract field option ID
    if ! value_or_value_id=$(echo "${field_option}" | jq -r '.id | tostring'); then
      log::error "Failed to extract Field Option ID from ${gql_file} API Response with jq"
      exit 2
    fi

  elif [[ "${has_iterations}" == "true" ]]; then
    # Iteration field (ProjectV2IterationField)
    field_type="iteration"

    # For iteration fields, we need to resolve special values to actual iteration IDs
    # Note: We'll resolve this later when we have the project ID
    value_or_value_id="${field_value}"

  else
    # Regular field (ProjectV2Field) - check if it's a date or text field
    # Try to parse as date first
    if [[ "${field_value}" =~ ^[0-9]{4}-[0-9]{2}-[0-9]{2}$ ]] && date -d "${field_value}" &> /dev/null; then
      field_type="date"
      value_or_value_id="${field_value}"
    else
      # Default to text field for anything else
      field_type="text"
      value_or_value_id="${field_value}"
    fi
  fi

  # If Debug mode
  if [[ -n "${DEBUG_MODE:-false}" ]]; then
    log::debug "Field name: ${field_name}"
    log::debug "Field type: ${field_type}"
    log::debug "Field value: ${field_value}"
  fi

  # Return field ID, type, and value
  echo -e "${field_id}\n${field_type}\n${value_or_value_id}"
}

get_iteration_id() {
  # Resolves iteration special values (@current, @next, @previous) to actual iteration IDs
  # ---
  # Arguments:
  #   $1: Project ID
  #   $2: Iteration Field ID
  #   $3: Iteration value (@current, @next, @previous, or iteration name)
  # ---
  # Returns:
  #   Iteration ID (printed to stdout)
  # ---
  # Errors:
  #   2 if api request fails
  #   2 if jq fails
  #   1 if iteration value cannot be resolved

  declare -r project_id="${1}"
  declare -r field_id="${2}"
  declare -r iteration_value="${3}"

  declare -r gql_file="project/get_project_iterations.graphql"

  local iterations
  # !WARNING: kcov stops working if lines inside command substitutions are split
  if ! iterations=$(gh api graphql --paginate --slurp -F query="@${GQL_DIR}/${gql_file}" -F projectId="${project_id}"); then
    log::error "${gql_file} API Request failed:"
    log::debug::beautify_json "${iterations}"
    exit 2
  fi

  log::debug "${gql_file} API Response:"
  log::debug::beautify_json "${iterations}"

  # Find the iteration field we're working with
  local iteration_field
  if ! iteration_field=$(echo "${iterations}" | jq -r ".[0].data.node.fields.nodes[] | select(.id == \"${field_id}\")"); then
    log::error "Failed to find iteration field with ID ${field_id}"
    exit 2
  fi

  # Handle special values
  case "${iteration_value}" in
    "@current")
      # Get the current iteration (the one that includes today or the next upcoming one)
      local today
      if ! today=$(date +%Y-%m-%d); then
        log::error "Failed to get current date"
        exit 2
      fi

      # First try to find an iteration that has started and is current (based on start date and duration)
      local current_iteration_id
      if ! current_iteration_id=$(echo "${iteration_field}" | jq -r --arg today "${today}" '
        .configuration.iterations[] |
        select(.startDate <= $today) |
        select(if .duration then
          ((.startDate | strptime("%Y-%m-%d") | mktime) + (.duration * 24 * 3600)) >= ($today | strptime("%Y-%m-%d") | mktime)
          else true end) |
        .id' | tail -n 1); then
        current_iteration_id=""
      fi

      # If no current iteration (all are in the future), get the first upcoming one
      if [[ -z "${current_iteration_id}" || "${current_iteration_id}" == "null" ]]; then
        if ! current_iteration_id=$(echo "${iteration_field}" | jq -r --arg today "${today}" '
          .configuration.iterations[] |
          select(.startDate > $today) |
          .id' | head -n 1); then
          current_iteration_id=""
        fi
      fi

      # If still no iteration found, get the latest one (regardless of dates)
      if [[ -z "${current_iteration_id}" || "${current_iteration_id}" == "null" ]]; then
        if ! current_iteration_id=$(echo "${iteration_field}" | jq -r '
          .configuration.iterations[-1].id // empty'); then
          current_iteration_id=""
        fi
      fi

      if [[ -z "${current_iteration_id}" || "${current_iteration_id}" == "null" ]]; then
        log::error "No iterations found for @current"
        exit 1
      fi

      echo "${current_iteration_id}"
      ;;
    "@next")
      # Get the next iteration after current
      local today
      if ! today=$(date +%Y-%m-%d); then
        log::error "Failed to get current date"
        exit 2
      fi

      # Find the next iteration after today
      local next_iteration_id
      if ! next_iteration_id=$(echo "${iteration_field}" | jq -r --arg today "${today}" '
        [.configuration.iterations[] | select(.startDate > $today)] |
        sort_by(.startDate) |
        .[0].id // empty'); then
        next_iteration_id=""
      fi

      if [[ -z "${next_iteration_id}" || "${next_iteration_id}" == "null" ]]; then
        log::error "No next iteration found for @next"
        exit 1
      fi

      echo "${next_iteration_id}"
      ;;
    "@previous")
      # Get the previous iteration before current
      local today
      if ! today=$(date +%Y-%m-%d); then
        log::error "Failed to get current date"
        exit 2
      fi

      # Find the most recent iteration before today
      local previous_iteration_id
      if ! previous_iteration_id=$(echo "${iteration_field}" | jq -r --arg today "${today}" '
        [.configuration.iterations[] | select(.startDate < $today)] |
        sort_by(.startDate) |
        .[-1].id // empty'); then
        previous_iteration_id=""
      fi

      if [[ -z "${previous_iteration_id}" || "${previous_iteration_id}" == "null" ]]; then
        log::error "No previous iteration found for @previous"
        exit 1
      fi

      echo "${previous_iteration_id}"
      ;;
    *)
      # Try to find iteration by name/title
      local iteration_id
      if ! iteration_id=$(echo "${iteration_field}" | jq -r --arg title "${iteration_value}" '
        .configuration.iterations[] |
        select(.title == $title) |
        .id'); then
        log::error "Failed to find iteration with name '${iteration_value}'"
        exit 1
      fi

      if [[ -z "${iteration_id}" || "${iteration_id}" == "null" ]]; then
        log::error "No iteration found with name '${iteration_value}'"
        log::info "Available iterations:"
        if ! echo "${iteration_field}" | jq -r '.configuration.iterations[] | "- \(.title): \(.id) (starts: \(.startDate))"'; then
          log::error "Failed to list available iterations"
        fi
        exit 1
      fi

      echo "${iteration_id}"
      ;;
  esac
}

update_project_item_field() {
  # Updates any field of a GitHub Project Item based on field type
  # ---
  # Arguments:
  #   $1: Project ID
  #   $2: Project Item ID
  #   $3: Field ID
  #   $4: Field Type (single_select, date, iteration, text)
  #   $5: Value or Value ID
  # ---
  # Returns:
  #   0 on success
  # ---
  # Errors:
  #   2 if api request fails
  #   2 if jq fails
  #   1 if unsupported field type

  declare -r project_id="${1}"
  declare -r project_item_id="${2}"
  declare -r field_id="${3}"
  declare -r field_type="${4}"
  declare -r value="${5}"

  declare -r gql_file="project/update_project_item_field.graphql"

  local updated_field
  # !WARNING: kcov stops working if lines inside command substitutions are split

  case "${field_type}" in
    "single_select")
      if ! updated_field=$(gh api graphql -F query="@${GQL_DIR}/${gql_file}" -F projectId="${project_id}" -F itemId="${project_item_id}" -F fieldId="${field_id}" -f singleSelectOptionId="${value}"); then
        log::error "${gql_file} API Request failed for single select field:"
        log::debug::beautify_json "${updated_field}"
        exit 2
      fi
      ;;
    "date")
      if ! updated_field=$(gh api graphql -F query="@${GQL_DIR}/${gql_file}" -F projectId="${project_id}" -F itemId="${project_item_id}" -F fieldId="${field_id}" -F date="${value}"); then
        log::error "${gql_file} API Request failed for date field:"
        log::debug::beautify_json "${updated_field}"
        exit 2
      fi
      ;;
    "iteration")
      if ! updated_field=$(gh api graphql -F query="@${GQL_DIR}/${gql_file}" -F projectId="${project_id}" -F itemId="${project_item_id}" -F fieldId="${field_id}" -f iterationId="${value}"); then
        log::error "${gql_file} API Request failed for iteration field:"
        log::debug::beautify_json "${updated_field}"
        exit 2
      fi
      ;;
    "text")
      if ! updated_field=$(gh api graphql -F query="@${GQL_DIR}/${gql_file}" -F projectId="${project_id}" -F itemId="${project_item_id}" -F fieldId="${field_id}" -F text="${value}"); then
        log::error "${gql_file} API Request failed for text field:"
        log::debug::beautify_json "${updated_field}"
        exit 2
      fi
      ;;
    *)
      log::error "Unsupported field type: ${field_type}"
      exit 1
      ;;
  esac

  log::debug "${gql_file} API Response:"
  log::debug::beautify_json "${updated_field}"
}

main() {
  validations::check_required_vars "GH_ORG" "GH_REPO_NAME" "ISSUE_NUMBER" "PROJECT_ITEM_FIELD_NAME" "PROJECT_ITEM_FIELD_VALUE" "GH_TOKEN"
  validations::check_required_bins "gh" "jq"

  log::info "Updating GitHub Project Item linked to GitHub Issue #${ISSUE_NUMBER:?} in ${GH_ORG:?}/${GH_REPO_NAME:?} to set field '${PROJECT_ITEM_FIELD_NAME:?}' to '${PROJECT_ITEM_FIELD_VALUE:?}'..."
  log::info "Making GraphQL API request for fetching GitHub Project ID and GitHub Project Item ID..."

  declare -r project_id_and_project_item_id="$(get_project_id_and_project_item_id "${GH_ORG}" "${GH_REPO_NAME}" "${ISSUE_NUMBER}")"

  mapfile -t project_ids <<< "${project_id_and_project_item_id}"

  declare -r project_id="${project_ids[0]}"
  declare -r project_item_id="${project_ids[1]}"

  log::debug "GitHub Project ID: ${project_id}"
  log::debug "GitHub Project Item ID: ${project_item_id}"

  log::info "Making GraphQL API request for fetching GitHub Project Field information..."

  declare -r field_info="$(get_field_info "${project_item_id}" "${PROJECT_ITEM_FIELD_NAME}" "${PROJECT_ITEM_FIELD_VALUE}")"

  mapfile -t field_details <<< "${field_info}"

  declare -r field_id="${field_details[0]}"
  declare -r field_type="${field_details[1]}"
  declare field_value="${field_details[2]}"

  # For iteration fields, resolve special values to iteration IDs
  if [[ "${field_type}" == "iteration" ]]; then
    if [[ "${field_value}" == "@current" || "${field_value}" == "@next" || "${field_value}" == "@previous" ]] || ! [[ "${field_value}" =~ ^PVTI_ ]]; then
      # Resolve special values (@current, etc.) or iteration names to iteration IDs
      # Only pass through values that already look like iteration IDs (start with PVTI_)
      field_value="$(get_iteration_id "${project_id}" "${field_id}" "${field_value}")"
    fi
  fi

  log::debug "Field ID: ${field_id}"
  log::debug "Field Type: ${field_type}"
  log::debug "Field Value: ${field_value}"

  log::info "Making GraphQL API request for updating GitHub Project Item..."

  update_project_item_field "${project_id}" "${project_item_id}" "${field_id}" "${field_type}" "${field_value}"

  log::info "Updated GitHub Project Item that is linked to GitHub Issue #${ISSUE_NUMBER}'s field '${PROJECT_ITEM_FIELD_NAME}' to '${PROJECT_ITEM_FIELD_VALUE}' successfully"
}

# Execute main function when shell runs script directly (not sourced)
# coverage-ignore-begin
if [[ "${BASH_SOURCE[0]}" == "${0}" ]]; then
  main
fi
# coverage-ignore-end

# Contains AI-generated edits. Instructions: .github/instructions/bash.instructions.md
