#!/usr/bin/env bash
# Use the environment's bash interpreter for portability.

# --- Description ---
# Create symlinks for shared terraform files in each resource module directory recursively
# ---
# 各terraform resource moduleディレクトリに共通terraformファイルのシンボリックリンクを再帰的に作成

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

symlink_shared_files_to_module() {
  # Create symlinks for all shared terraform files in a single resource module directory
  # ---
  # Arguments:
  #   $1: Resource module directory path
  #   $2: Terraform provider name (e.g. aws, github)
  #   $3: Repository root directory path
  # ---
  # Returns:
  #   0 on success

  declare -r module_dir="${1}"
  declare -r tf_provider="${2}"
  declare -r repo_root="${3}"

  local shared_relpath
  shared_relpath="$(realpath --canonicalize-missing --relative-to "${module_dir}" "${repo_root}/infra/terraform/shared")"

  local provider_shared_relpath
  provider_shared_relpath="$(realpath --canonicalize-missing --relative-to "${module_dir}" "${repo_root}/infra/terraform/${tf_provider}/shared")"

  # Symlink common shared files
  ln -s -f -v "${shared_relpath}/variables_common.tf" "${module_dir}/variables_common.tf"
  ln -s -f -v "${shared_relpath}/locals_common.tf" "${module_dir}/locals_common.tf"
  ln -s -f -v "${shared_relpath}/data_common.tf" "${module_dir}/data_common.tf"

  # Symlink provider-specific shared files
  ln -s -f -v "${provider_shared_relpath}/variables_${tf_provider}.tf" "${module_dir}/variables_${tf_provider}.tf"
  ln -s -f -v "${provider_shared_relpath}/provider.tf" "${module_dir}/provider.tf"
}

main() {
  declare -r tf_provider="${1:?'tf_provider is required'}"
  declare -r repo_root="${2:?'repo_root is required'}"
  declare -r resource_modules_dir="${repo_root}/infra/terraform/${tf_provider}/modules/resource"

  if [[ ! -d "${resource_modules_dir}" ]]; then
    log::info "No resource modules directory found at '${resource_modules_dir}', skipping."
    exit 0
  fi

  # Find all directories containing .tf files recursively (actual terraform modules), excluding tests/ directories
  local resource_module_dirs
  mapfile -t resource_module_dirs < <(find "${resource_modules_dir}" -not -path "*/tests/*" -name "*.tf" -printf '%h\n' | sort -u)

  if [[ ${#resource_module_dirs[@]} -eq 0 ]]; then
    log::info "No resource modules found in '${resource_modules_dir}', skipping."
    exit 0
  fi

  log::info "Creating symlinks for shared files in resource modules for provider: ${tf_provider}"

  for dir in "${resource_module_dirs[@]}"; do
    symlink_shared_files_to_module "${dir}" "${tf_provider}" "${repo_root}"
  done
}

# Execute main function when shell runs script directly (not sourced)
# coverage-ignore-begin
if [[ "${BASH_SOURCE[0]}" == "${0}" ]]; then
  main "${@}"
fi
# coverage-ignore-end
