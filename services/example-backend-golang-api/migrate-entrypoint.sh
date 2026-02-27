#!/bin/sh
set -euo pipefail

# These variables are injected by ECS task definition at runtime
# shellcheck disable=SC2154
ENCODED_PASSWORD=$(printf '%s' "${DB_PASSWORD}" | jq -sRr @uri)
# shellcheck disable=SC2154
export DATABASE_URL="postgres://${DB_USER}:${ENCODED_PASSWORD}@${DB_HOST}:${DB_PORT}/${DB_NAME}?sslmode=require"

echo "==> Running dbmate migrate against ${DB_HOST}:${DB_PORT}/${DB_NAME}..."
exec dbmate --no-dump-schema migrate
