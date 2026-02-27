#!/usr/bin/env bash
# Use the environment's bash interpreter for portability.

# --- Description ---
# Generates .gitignore from gitignore.io templates
# ---
# テンプレートから指定の.gitignoreを生成させるスクリプト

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

# refs:
# - gitignore.io: https://www.toptal.com/developers/gitignore

if [[ ! -f .gitignore ]]; then
  touch .gitignore
fi

echo "writing to .gitignore...(this may take 1+ minutes, please wait)"

MANUALLY_ADDED="$(sed -n -e '/# manually added #/,$p' .gitignore)"
readonly MANUALLY_ADDED

cat << EOF > .gitignore
# ---------- generated: start ----------

# 以下はbash scriptでgitignore.ioから取得したテンプレート
# !! テンプレートの内容は直に編集しないでください(最新のテンプレートの取得やテンプレートを追加する際に全て上書きするため)
# 打ち消したり、追加する場合はテンプレート群より下の行に追記してください

# テンプレート取得元: https://docs.gitignore.io/use/api

# Credit to: https://www.toptal.com/developers/gitignore

# Created by https://www.toptal.com/developers/gitignore/api/dotenv
# Edit at https://www.toptal.com/developers/gitignore?templates=dotenv

EOF

TARGETS=(
  "dotenv"
  "terraform"
  "terragrunt"
  "jsonnet"
  "python"
  "testinfra"
  "matlab"
  "node"
  "react"
  "reactnative"
  "vuejs"
  "nuxtjs"
  "go"
  "java"
  "maven"
  "gradle"
  "groovy"
  "lua"
  "zsh"
  "fish"
  "macos"
  "windows"
  "linux"
  "nohup"
  "backup"
  "ssh"
  "batch"
  "certificates"
  "diskimage"
  "direnv"
  "git"
  "gpg"
  "firebase"
  "redis"
  "ansible"
  "visualstudiocode"
  "jetbrains+all"
  "eclipse"
  "vim"
  "emacs"
  "localstack"
  "sam+config"
  "snyk"
)
readonly TARGETS

for TARGET in "${TARGETS[@]}"; do
  curl -sL "https://www.gitignore.io/api/${TARGET}" >> .gitignore
  echo "${TARGET} finished."
done

cat << EOF >> .gitignore

# ---------- generated: end ----------

# !! これより上の行は編集しないでください(最新のテンプレートの取得やテンプレートを追加する際に全て上書きするため)
# 打ち消したり、追加する場合はこれより下の行に追記してください

# manually added #

EOF

# 手動で追加されていた内容を.gitignoreの最後に追記
if [[ "${MANUALLY_ADDED}" != "" ]]; then
  echo "${MANUALLY_ADDED}" >> .gitignore
elif ! grep -q "# manually added #" .gitignore; then
  cat << EOF >> .gitignore
# manually added #
EOF
fi

echo "done."
