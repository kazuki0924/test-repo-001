#!/usr/bin/env bash
# Use the environment's bash interpreter for portability.

# --- Description ---
# Badge utility functions for creating and managing badge URLs
# ---
# バッジURLの作成と管理のためのユーティリティ関数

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

# ---
# Shared badge related functions ---
# ---

badge::serialize_badge_content() {
  # Serializes text to be used in shields.io badge URLs
  # ---
  # Arguments:
  #   $1: Text to serialize
  # ---
  # Returns:
  #   Serialized text (printed to stdout)
  # ---
  # Errors:
  #   None

  local text="${1}"
  # Replace hyphens with double hyphens
  text="${text//-/--}"
  # Replace spaces with %20
  text="${text// /%20}"
  echo "${text}"
}

badge::create_static_badge() {
  # Creates a static badge markdown with the given content and color
  # ---
  # Arguments:
  #   $1: Left text (label)
  #   $2: Right text (message)
  #   $3: Badge color
  # ---
  # Returns:
  #   Markdown for the static badge (printed to stdout)
  # ---
  # Errors:
  #   None

  local left_text="${1}"
  local right_text="${2}"
  local color="${3}"

  local serialized_left_text
  serialized_left_text="$(badge::serialize_badge_content "${left_text}")"

  local serialized_right_text
  serialized_right_text="$(badge::serialize_badge_content "${right_text}")"

  echo "![Static Badge](https://img.shields.io/badge/${serialized_left_text}-${serialized_right_text}-${color})"
}

# Contains AI-generated edits. Instructions: .github/instructions/bash.instructions.md
