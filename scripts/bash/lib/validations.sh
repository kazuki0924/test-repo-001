#!/usr/bin/env bash
# Use the environment's bash interpreter for portability.

# --- Description ---
# Shared validation functions for checking required variables, binaries, and files
# ---
# 必要な変数、バイナリ、ファイルをチェックするための共有バリデーション関数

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
# Shared validation functions
# ---

# --- Source dependencies ---
source "$(dirname "${BASH_SOURCE[0]}")/log.sh"

validations::check_required_vars() {
  # Checks if the provided environment variables are set and not empty
  # ---
  # Arguments:
  #   $@: List of environment variable names to check (array)
  # ---
  # Returns:
  #   0 if all variables are set and not empty
  # ---
  # Errors:
  #   exit 1 if no variable names are provided
  #   exit 1 if any variable is not set or empty
  # ---
  # Examples:
  #   validations::check_required_vars "HOME"           # Check single variable
  #   validations::check_required_vars "USER" "HOME"    # Check multiple variables

  declare -r required_vars=("${@}") # Accept variable names as arguments
  local var_name                    # Loop variable
  local all_present=0               # Standard shell convention: 0 for success
  local missing_list=()             # Track missing variables
  local value                       # Store the value of each variable

  # Empty argument list is an error
  if [[ "${#required_vars[@]}" -eq 0 ]]; then
    log::error "${FUNCNAME[0]}() requires at least one variable name"
    exit 1
  fi

  # Check each variable
  for var_name in "${required_vars[@]}"; do
    # Use indirect expansion to get the value of the variable
    value="${!var_name:-}"

    if [[ -z "${value}" ]]; then
      log::error "${var_name} environment variable is required"
      all_present=1                 # Set to failure code
      missing_list+=("${var_name}") # Track which are missing
    fi
  done

  # If any variables were missing, show consolidated error
  if [[ "${all_present}" -ne 0 ]] && [[ "${#missing_list[@]}" -gt 1 ]]; then
    # Create a space-separated string from the array
    local missing_vars
    # Use printf with '%s ' format to ensure space separation, then trim the trailing space
    missing_vars=$(printf '%s ' "${missing_list[@]}")
    missing_vars="${missing_vars% }"
    log::error "Missing required environment variables: ${missing_vars}"
    exit 1
  fi

  return "${all_present}" # Return 0 if all vars were present
}

validations::check_required_bins() {
  # Checks if the provided binary executables are available in PATH
  # ---
  # Arguments:
  #   $@: List of binary names to check (array)
  # ---
  # Returns:
  #   0 if all binaries are found in PATH
  # ---
  # Errors:
  #   exit 1 if no binary names are provided
  #   exit 1 if any binary is not found in PATH
  # ---
  # Examples:
  #   validations::check_required_bins "git"           # Check single binary
  #   validations::check_required_bins "git" "docker"  # Check multiple binaries

  declare -r required_bins=("${@}") # Accept binary names as arguments
  local bin_name                    # Loop variable
  local all_present=0               # Standard shell convention: 0 for success
  local missing_list=()             # Track missing binaries
  local path_found                  # Store the path of each binary

  # Empty argument list is an error
  if [[ "${#required_bins[@]}" -eq 0 ]]; then
    log::error "${FUNCNAME[0]}() requires at least one binary name"
    exit 1
  fi

  # Check each binary
  for bin_name in "${required_bins[@]}"; do
    # Use command -v to check if binary exists in PATH
    path_found=$(command -v "${bin_name}" 2> /dev/null || true)

    if [[ -z "${path_found}" ]]; then
      log::error "${bin_name} binary is required but not found in PATH"
      all_present=1                 # Set to failure code
      missing_list+=("${bin_name}") # Track which are missing
    fi
  done

  # If any binaries were missing, show consolidated error
  if [[ "${all_present}" -ne 0 ]] && [[ "${#missing_list[@]}" -gt 1 ]]; then
    # Create a space-separated string from the array
    local missing_bins
    # Use printf with '%s ' format to ensure space separation, then trim the trailing space
    missing_bins=$(printf '%s ' "${missing_list[@]}")
    missing_bins="${missing_bins% }"
    log::error "Missing required binaries: ${missing_bins}"
    exit 1
  fi

  return "${all_present}" # Return 0 if all bins were present
}

validations::check_required_files() {
  # Checks if the provided files exist and are readable
  # ---
  # Arguments:
  #   $@: List of file paths to check (array)
  # ---
  # Returns:
  #   0 if all files exist and are readable
  # ---
  # Errors:
  #   exit 1 if no file paths are provided
  #   exit 1 if any file does not exist or is not readable
  # ---
  # Examples:
  #   validations::check_required_files "/path/to/file.txt"                 # Check single file
  #   validations::check_required_files "/path/to/file1" "/path/to/file2"   # Check multiple files

  declare -r required_files=("${@}") # Accept file paths as arguments
  local file_path                    # Loop variable
  local all_present=0                # Standard shell convention: 0 for success
  local missing_list=()              # Track missing files

  # Empty argument list is an error
  if [[ "${#required_files[@]}" -eq 0 ]]; then
    log::error "${FUNCNAME[0]}() requires at least one file path"
    exit 1
  fi

  # Check each file
  for file_path in "${required_files[@]}"; do
    if [[ ! -f "${file_path}" ]]; then
      log::error "Required file not found: ${file_path}"
      all_present=1                  # Set to failure code
      missing_list+=("${file_path}") # Track which are missing
    elif [[ ! -r "${file_path}" ]] || [[ -n "${TEST_UNREADABLE_FILE:-}" && "${file_path}" == "${TEST_UNREADABLE_FILE}" ]]; then
      log::error "Required file exists but is not readable: ${file_path}"
      all_present=1                  # Set to failure code
      missing_list+=("${file_path}") # Track which are missing
    fi
  done

  # If any files were missing, show consolidated error
  if [[ "${all_present}" -ne 0 ]] && [[ "${#missing_list[@]}" -gt 1 ]]; then
    # Create a line-separated string from the array
    local missing_files
    missing_files=$(printf '  - %s\n' "${missing_list[@]}")
    log::error "Missing required files:\n${missing_files}"
    exit 1
  fi

  return "${all_present}" # Return 0 if all files were present
}
