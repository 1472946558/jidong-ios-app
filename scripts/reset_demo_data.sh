#!/usr/bin/env bash
set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
PROJECT_ROOT="$(cd "${SCRIPT_DIR}/.." && pwd)"
cd "${PROJECT_ROOT}"

if docker compose version >/dev/null 2>&1; then
  COMPOSE_CMD=(docker compose)
elif command -v docker-compose >/dev/null 2>&1; then
  COMPOSE_CMD=(docker-compose)
else
  echo "Neither 'docker compose' nor 'docker-compose' is available."
  exit 1
fi

"${COMPOSE_CMD[@]}" up -d treehole-mysql
"${COMPOSE_CMD[@]}" run --rm \
  -e APP_TASK=reset-demo \
  -e TREEHOLE_ENABLE_DEMO_SEED="${TREEHOLE_ENABLE_DEMO_SEED:-true}" \
  treehole-api
