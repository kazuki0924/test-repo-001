#!/usr/bin/env bash
# Use the environment's bash interpreter for portability.

# --- Description ---
# Prompt the user to log in to GitHub and AWS if not already logged in.
# ---
# ログインしていない場合、GitHubとAWSにログインするようにユーザーに促す

if [[ "${CI:-}" == "true" ]]; then
	exit 0
fi

# Skip login checks if SKIP_PROMPT_LOGIN is set
if [[ "${SKIP_PROMPT_LOGIN:-}" == "true" ]]; then
	exit 0
fi

# Cache login status to avoid network calls on every terminal open
# Re-check after TTL expires (default: 1 hour)
CACHE_DIR="/tmp/.devcontainer-login-cache"
CACHE_TTL_SECONDS="${PROMPT_LOGIN_CACHE_TTL:-3600}"
mkdir -p "${CACHE_DIR}"

is_cache_valid() {
	local cache_file="$1"
	[[ -f "${cache_file}" ]] || return 1
	local file_age
	file_age=$(($(date +%s) - $(date -r "${cache_file}" +%s)))
	[[ ${file_age} -le ${CACHE_TTL_SECONDS} ]]
}

echo "Checking if you are logged in to GitHub..."

if is_cache_valid "${CACHE_DIR}/gh_auth"; then
	echo "Already logged in to GitHub (cached)"
elif gh auth status >/dev/null 2>&1; then
	echo "Already logged in to GitHub"
	touch "${CACHE_DIR}/gh_auth"
else
	rm -f "${CACHE_DIR}/gh_auth"
	cat <<'EOF'
You are not logged in to GitHub. Please log in using the following command:
gh auth login
EOF
fi

# ! Manual step required: change the following variables according to the project's AWS SSO setup
echo "Checking if you are logged in to AWS..."
if is_cache_valid "${CACHE_DIR}/aws_auth"; then
	echo "Already logged in to AWS (cached)"
elif aws sts get-caller-identity >/dev/null 2>&1; then
	echo "Already logged in to AWS"
	touch "${CACHE_DIR}/aws_auth"
else
	rm -f "${CACHE_DIR}/aws_auth"
	cat <<'EOF'
You are not logged in to AWS. Please log in using one of the following commands:

export AWS_PROFILE="project-a-dev" && aws sso login
export AWS_PROFILE="platform" && aws sso login
EOF
fi
