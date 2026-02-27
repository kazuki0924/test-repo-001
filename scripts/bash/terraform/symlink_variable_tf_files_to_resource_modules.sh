#!/usr/bin/env bash
# Use the environment's bash interpreter for portability.

# --- Description ---
# Create symlinks for variables files in each terraform resource module directory
# ---
# 各terraform resource moduleディレクトリにvariablesファイルのシンボリックリンクを作成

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

declare -r tf_provider="${1:-aws}" # Default to 'aws' if not provided

if [[ -d "${PROJECT_ROOT:?}/infra/terraform/${tf_provider}/modules/resource" ]]; then
  log::info "Creating symlinks for variables files in resource modules for provider: ${tf_provider}"
else
  log::error "The directory '${PROJECT_ROOT:?}/infra/terraform/${tf_provider}/modules/resource' does not exist."
  exit 0
fi

for dir in "${PROJECT_ROOT:?}"/infra/terraform/"${tf_provider}"/modules/resource/*; do
  SHARED_RELPATH="$(realpath --canonicalize-missing --relative-to "${dir}" "${PROJECT_ROOT:?}"/infra/terraform/shared)"

  ln -s -f -v "${SHARED_RELPATH}/variables_common.tf" "${dir}/variables_common.tf"

  PROVIDER_SHARED_RELPATH="$(realpath --canonicalize-missing --relative-to "${dir}" "${PROJECT_ROOT:?}"/infra/terraform/"${tf_provider}"/shared)"

  ln -s -f -v "${PROVIDER_SHARED_RELPATH}/variables_${tf_provider}.tf" "${dir}/variables_${tf_provider}.tf"
done
