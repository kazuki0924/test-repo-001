#!/usr/bin/env bash
# Use the environment's bash interpreter for portability.

# --- Description ---
# Runs explainshell for Bash IDE VSCode extension
# ---
# Bash IDE VSCode拡張用にのexplainshellを実行する(devcontainer内での実行では動かず、ホストマシン側での実行が必要な点に注意)

# !WARNING: run this in the host machine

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

# clone explainshell
git clone https://github.com/idank/explainshell ~/explainshell
cd ~/explainshell || exit 1

# run docker compose
docker compose up --build --detach

# get db dump
curl --location --output ~/explainshell/dump.gz https://github.com/idank/explainshell/releases/download/db-dump/dump.gz

# copy db dump to db container
DB_CONTAINER="$(docker compose ps -q db)"
docker cp ~/explainshell/dump.gz "${DB_CONTAINER}":/tmp/dump.gz

# restore db dump
docker compose exec db sh -c "mongorestore --archive --gzip < /tmp/dump.gz"
