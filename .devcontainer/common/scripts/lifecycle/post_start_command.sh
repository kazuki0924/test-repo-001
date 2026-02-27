#!/usr/bin/env bash
# Use the environment's bash interpreter for portability.

# --- Description ---
# postStartCommand: Running scripts inside the devcontainer after the container started
# ---
# postStartCommand: コンテナ起動後にdevcontainer内でスクリプトを実行する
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

# [.env]
export PROJECT_ROOT="${HOME}/${GH_REPO_NAME:?}"
# Load the env files in root to quickly update the env vars when they are changed without needing to rebuild the devcontainer
[[ -f "${PROJECT_ROOT}/.env" ]] && source "${PROJECT_ROOT}/.env"
[[ -f "${PROJECT_ROOT}/.env.tool-versions" ]] && source "${PROJECT_ROOT}/.env.tool-versions"

echo "running python setup:"
if command -v uv &>/dev/null; then
	# install dev dependencies(e.g. pydantic, httpx etc.)
	if [[ -d scripts/python ]]; then
		cd scripts/python
		uv sync
		cd -
	fi
fi

if command -v mypy &>/dev/null; then
	mypy --install-types --non-interactive || true
fi
echo "python setup done"

echo "running node setup:"
# install dev dependencies(e.g. prettier, eslint, etc.)
if command -v pnpm &>/dev/null; then
	pnpm install --frozen-lockfile
fi
echo "node setup done"

echo "running terraform setup:"
# tflint
if command -v tflint &>/dev/null; then
	tflint --init
fi
echo "terraform setup done"

echo "running pre-commit setup:"
if command -v pre-commit &>/dev/null; then
	pre-commit install --install-hooks
fi
echo "pre-commit setup done"

echo "running aws sso setup:"

# ! Manual step required: change the following variables according to the project's AWS SSO setup
# aws sso setup: platform account
aws configure --profile "${AWS_PROFILE_PLATFORM:?}" set sso_start_url "${AWS_SSO_START_URL:?}"
aws configure --profile "${AWS_PROFILE_PLATFORM:?}" set sso_region "${AWS_DEFAULT_REGION:?}"
aws configure --profile "${AWS_PROFILE_PLATFORM:?}" set sso_account_id "${AWS_ACCOUNT_ID_PLATFORM:?}"
aws configure --profile "${AWS_PROFILE_PLATFORM:?}" set sso_role_name "${AWS_SSO_ROLE_PLATFORM:?}"

# aws sso setup: project-a-dev account
aws configure --profile "${AWS_PROFILE_PROJECT_A_DEV:?}" set sso_start_url "${AWS_SSO_START_URL:?}"
aws configure --profile "${AWS_PROFILE_PROJECT_A_DEV:?}" set sso_region "${AWS_DEFAULT_REGION:?}"
aws configure --profile "${AWS_PROFILE_PROJECT_A_DEV:?}" set sso_account_id "${AWS_ACCOUNT_ID_PROJECT_A_DEV:?}"
aws configure --profile "${AWS_PROFILE_PROJECT_A_DEV:?}" set sso_role_name "${AWS_SSO_ROLE_PROJECT_A_DEV:?}"

# aws profile setup: management account (uses IAM credentials, not SSO)
aws configure --profile "${AWS_PROFILE_MANAGEMENT:?}" set region "${AWS_DEFAULT_REGION:?}"

echo "aws sso setup done"

# Symlink scripts
# ln -s -f -v "${PROJECT_ROOT}/scripts/bash/k8s/helmfmt.sh" ~/.local/bin/helmfmt
ln -s -f -v "${PROJECT_ROOT}/scripts/bash/lib/log.sh" ~/.local/lib/log.sh
ln -s -f -v "${PROJECT_ROOT}/scripts/bash/lib/validations.sh" ~/.local/lib/validations.sh

# Prompt login
bash "${PROJECT_ROOT}/.devcontainer/common/scripts/terminal/prompt_login.sh" || true
