#!/usr/bin/env bash
# Use the environment's bash interpreter for portability.

# --- Description ---
# Syncs all files from the current repository to a target using rsync.
#
# Modes:
#   - Local mode (TARGET_DIR is set): rsyncs files directly to a local directory.
#   - CI mode (TARGET_DIR is not set): clones the target repository, rsyncs files,
#     creates a branch, commits, pushes, and opens a pull request.
# ---
# rsyncを使用して現在のrepositoryのすべてのファイルをターゲットに同期する。
#
# モード:
#   - ローカルモード (TARGET_DIR が設定されている場合): ローカルディレクトリに直接rsyncする。
#   - CIモード (TARGET_DIR が設定されていない場合): ターゲットrepositoryをクローンし、
#     rsyncでファイルを同期し、ブランチを作成、コミット、プッシュ、PRを作成する。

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
source "$(dirname "${BASH_SOURCE[0]}")/../../lib/log.sh"
source "$(dirname "${BASH_SOURCE[0]}")/../../lib/validations.sh"

# --- Required environment variables ---
# SOURCE_REPO_DIR: Path to the checked-out source repository
#
# Local mode (TARGET_DIR is set):
#   TARGET_DIR: Path to the local directory to rsync files into
#
# CI mode (TARGET_DIR is not set):
#   GH_TOKEN: GitHub token for authentication (set by GitHub App token step)
#   TARGET_REPO: Target repository in "owner/repo" format
#   TARGET_BASE_BRANCH: Base branch in the target repository (e.g., "main")

sync_files_to_local() {
	# Rsyncs files from the source directory to a local target directory
	# ---
	# Arguments:
	#   None (uses environment variables: SOURCE_REPO_DIR, TARGET_DIR)
	# ---
	# Returns:
	#   0 on success
	# ---
	# Errors:
	#   exit 1 if rsync fails

	log::info "Syncing files from source to local target directory: ${TARGET_DIR}"
	rsync -av --delete \
		--exclude='.git' \
		"${SOURCE_REPO_DIR}/" \
		"${TARGET_DIR}/"
}

sync_files_to_target() {
	# Clones the target repository, rsyncs files from the source, and returns the clone path
	# ---
	# Arguments:
	#   None (uses environment variables)
	# ---
	# Returns:
	#   0 on success
	# ---
	# Errors:
	#   exit 1 if clone or rsync fails

	declare -r target_clone_dir="/tmp/target-repo"

	log::info "Cloning target repository: ${TARGET_REPO} (branch: ${TARGET_BASE_BRANCH})"
	gh repo clone "${TARGET_REPO}" "${target_clone_dir}" -- --branch "${TARGET_BASE_BRANCH}" --single-branch >&2

	log::info "Syncing files from source to target repository"
	rsync -av --delete \
		--exclude='.git' \
		"${SOURCE_REPO_DIR}/" \
		"${target_clone_dir}/" >&2

	echo "${target_clone_dir}"
}

create_sync_branch() {
	# Creates a new branch in the target repository for the sync changes
	# ---
	# Arguments:
	#   $1: Path to the target repository clone
	# ---
	# Returns:
	#   0 on success

	declare -r target_dir="${1}"
	declare -r timestamp="$(date +%Y%m%d-%H%M%S)"
	declare -r branch_name="chore/sync-from-upstream-${timestamp}"

	git -C "${target_dir}" checkout -b "${branch_name}"

	echo "${branch_name}"
}

commit_changes() {
	# Stages and commits all changes in the target repository
	# ---
	# Arguments:
	#   $1: Path to the target repository clone
	#   $2: Source repository name for the commit message
	# ---
	# Returns:
	#   0 if changes were committed, 1 if no changes detected

	declare -r target_dir="${1}"
	declare -r source_repo="${2}"

	git -C "${target_dir}" config user.email "github-actions[bot]@users.noreply.github.com"
	git -C "${target_dir}" config user.name "github-actions[bot]"

	git -C "${target_dir}" add --all

	# Check if there are changes to commit
	if git -C "${target_dir}" diff --cached --quiet; then
		log::info "No changes detected between source and target repositories"
		return 1
	fi

	git -C "${target_dir}" commit -m "chore: sync files from ${source_repo}"

	return 0
}

push_and_create_pr() {
	# Pushes the sync branch and creates a pull request in the target repository
	# ---
	# Arguments:
	#   $1: Path to the target repository clone
	#   $2: Branch name to push
	#   $3: Source repository name for the PR description
	# ---
	# Returns:
	#   0 on success

	declare -r target_dir="${1}"
	declare -r branch_name="${2}"
	declare -r source_repo="${3}"

	log::info "Pushing branch '${branch_name}' to target repository"
	git -C "${target_dir}" remote set-url origin "https://x-access-token:${GH_TOKEN}@github.com/${TARGET_REPO}.git"
	git -C "${target_dir}" push -u origin "${branch_name}"

	log::info "Creating pull request in ${TARGET_REPO}"
	gh pr create \
		--repo "${TARGET_REPO}" \
		--base "${TARGET_BASE_BRANCH}" \
		--head "${branch_name}" \
		--title "chore: sync files from ${source_repo}" \
		--body "$(
			cat <<EOF
## Summary

- Automated file sync from \`${source_repo}\` to this repository
- All files have been updated to match the source repository using rsync

## Source

- Repository: \`${source_repo}\`
- Workflow run: ${GITHUB_SERVER_URL:-https://github.com}/${source_repo}/actions/runs/${GITHUB_RUN_ID:-unknown}
EOF
		)"
}

main() {
	validations::check_required_vars "SOURCE_REPO_DIR"
	validations::check_required_bins "rsync"

	# Local mode: rsync to a local directory and exit
	if [[ -n "${TARGET_DIR:-}" ]]; then
		sync_files_to_local
		log::info "Successfully synced files to ${TARGET_DIR}"
		return 0
	fi

	# CI mode: clone target repo, rsync, create branch, commit, push, and open PR
	validations::check_required_vars "GH_TOKEN" "TARGET_REPO" "TARGET_BASE_BRANCH"
	validations::check_required_bins "gh" "git"

	declare -r source_repo="${GITHUB_REPOSITORY:-unknown}"

	# Sync files from source to target
	declare -r target_dir="$(sync_files_to_target)"

	# Create a branch for the changes
	declare -r branch_name="$(create_sync_branch "${target_dir}")"
	log::info "Created branch: ${branch_name}"

	# Commit changes
	if ! commit_changes "${target_dir}" "${source_repo}"; then
		log::info "Repositories are already in sync. No pull request created."
		return 0
	fi

	# Push and create PR
	push_and_create_pr "${target_dir}" "${branch_name}" "${source_repo}"

	log::info "Successfully synced files and created pull request"
}

# Execute main when running directly
if [[ "${BASH_SOURCE[0]}" == "${0}" ]]; then
	main
fi
