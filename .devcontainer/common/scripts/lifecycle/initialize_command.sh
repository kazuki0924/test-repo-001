#!/usr/bin/env bash
# Use the environment's bash interpreter for portability.

# --- Description ---
# initializeCommand: Runs in the host machine prior to building the container
# ---
# initializeCommand: コンテナビルド前にホストマシンで実行するスクリプト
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

# ============================================================================
# .gitconfig
# ============================================================================

# Create .gitconfig in the host machine if it doesn't exist
# !IMPORTANT: In the host machine, please set up your git config with your name and email with the following commands if you haven't already:
# git config --global user.name Your Name
# git config --global user.email youremail@example.com
if [[ ! -e ~/.gitconfig ]]; then
	echo -e "\033[31m[WARNING] ~/.gitconfig does not exist on the host machine.\033[0m"
	echo -e "\033[31mIt is recommended to set up your git config. See: docs/manuals/001-devcontainer-setup.md\033[0m"
	touch ~/.gitconfig
fi

# ============================================================================
# .env
# ============================================================================

# Set GH_REPO_NAME in .env.sample based on the repository folder name
REPO_ROOT="$(pwd)"
GH_REPO_NAME="$(basename "${REPO_ROOT}")"
sed -i.bak "s|.*GH_REPO_NAME.*|export GH_REPO_NAME=\"${GH_REPO_NAME}\"|" .env.sample && rm -f .env.sample.bak

# .env: Create .env from .env.sample if it doesn't exist, otherwise update GH_REPO_NAME in the existing .env
if [[ ! -e .env ]]; then
	cp .env.sample .env
else
	if grep -q "GH_REPO_NAME" .env; then
		sed -i.bak "s|.*GH_REPO_NAME.*|export GH_REPO_NAME=\"${GH_REPO_NAME}\"|" .env && rm -f .env.bak
	else
		echo "export GH_REPO_NAME=\"${GH_REPO_NAME}\"" >>.env
	fi
fi

# Since docker-compose only supports single .env file, we combine all the env files here
# *NOTE: This environment variables are only used when building the containers in docker-compose, not inside the container
{
	cat ./.devcontainer/common/.env.devcontainer
	cat ./.env.tool-versions
	cat ./.env
} >./.devcontainer/common/.env
