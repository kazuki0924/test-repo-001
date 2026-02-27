#!/usr/bin/env bash
# Use the environment's bash interpreter for portability.

# --- Description ---
# postCreateCommand: Running scripts inside the devcontainer after the container is created
# ---
# postCreateCommand: コンテナ作成後にdevcontainer内でスクリプトを実行する
# refs: https://containers.dev/implementors/json_reference/#lifecycle-scripts

# --- Unofficial bash strict mode ---
# -E: Enable ERR trap inheritance in functions, command substitutions, and subshells.
# -e: Exit when a command exits with a non-zero status.
# -u: Treat unset variables and parameters as an error and exit.
# -o pipefail: Causes a pipeline to return the exit status of the last command in the pipe that failed.
set -Eeuo pipefail

# --- Default shell options ---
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

REPO_ROOT="$(pwd)"

# .bash_history: Bootstrap .bash_history with pre-defined history
if [[ ! -f "${REPO_ROOT}/bash-history/.bash_history" ]]; then
	cp "${REPO_ROOT}/.devcontainer/common/.bash_history.sample" "${REPO_ROOT}/bash-history/.bash_history"
fi
