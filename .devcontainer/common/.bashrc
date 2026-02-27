#!/usr/bin/env bash

# [Global variables]
export PROJECT_ROOT="${HOME}/${GH_REPO_NAME:?}"
export PATH="${HOME}/.local/bin:/usr/local/bin:${PATH}"

# [.env]
# Load the env files in root to quickly update the env vars when they are changed without needing to rebuild the devcontainer
[[ -f "${PROJECT_ROOT}/.env" ]] && source "${PROJECT_ROOT}/.env"
[[ -f "${PROJECT_ROOT}/.env.tool-versions" ]] && source "${PROJECT_ROOT}/.env.tool-versions"

# [bash]
# ensure history is appended to the history file and not overwritten
shopt -s histappend
# set history sizes
export HISTSIZE=20000
export HISTFILESIZE=20000
# get more colors
export HSTR_CONFIG=hicolor
# avoid duplicate entries and erase duplicates
export HISTIGNORE="&:ls:ls -a:cd:cd -:exit:*.vscode-server/extensions*"
export HISTCONTROL="erasedups:ignoredups:ignorespace"
export PROMPT_COMMAND="history -a; history -c; history -r; ${PROMPT_COMMAND}"
export HISTFILE="${PROJECT_ROOT}/bash-history/.bash_history"

# [hstr]
# replace Ctrl-R with hstr
if [[ $- =~ .*i.* ]]; then bind '"\C-r": "\C-a hstr -- \C-j"'; fi
if [[ $- =~ .*i.* ]]; then bind '"\C-xk": "\C-a hstr -k \C-j"'; fi
# NOTE: HSTR_TIOCSTI is no longer needed on newer kernels (6.2+) where TIOCSTI is disabled for security

# [bats]
export BATS_LIB_PATH="${HOME}/.local/lib/bats"

# [terragrunt]
export TG_PROVIDER_CACHE=1
export TG_CACHE_DIR="${PROJECT_ROOT}/.terragrunt-provider-cache"

# [python]
export PYENV_ROOT="${HOME}/.pyenv"
[[ -d ${PYENV_ROOT}/bin ]] && export PATH="${PYENV_ROOT}/bin:${PATH}"

if command -v pyenv &>/dev/null; then
	# shellcheck disable=SC2312
	eval "$(pyenv init - bash)"
fi

export UV_LINK_MODE="symlink"
export UV_CACHE_DIR="${PROJECT_ROOT}/.uv-cache"
export UV_PROJECT_ENVIRONMENT="${PROJECT_ROOT}/.venv"

# [cargo]
export PATH="/usr/local/cargo/bin:${PATH}"

# [go]
export GOPATH="${HOME}/opt/go"
export PATH="/usr/local/go/bin:${GOPATH}/bin:${PATH}"

# [pnpm]
export PNPM_HOME="${HOME}/.local/share/pnpm"
export PATH="${PNPM_HOME}:${PATH}"

# [starship]
if command -v starship &>/dev/null; then
	# shellcheck disable=SC2312
	eval "$(starship init bash)"
fi

export STARSHIP_CONFIG="${PROJECT_ROOT}/starship.toml"

# [zoxide]
if command -v zoxide &>/dev/null; then
	# shellcheck disable=SC2312
	eval "$(zoxide init bash)"
fi

# [k8s]
export KUBECONFIG="${HOME}/.kube/config"

# [misc]

# Prompt login
bash "${PROJECT_ROOT}/.devcontainer/common/scripts/terminal/prompt_login.sh" || true
