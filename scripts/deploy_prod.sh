#!/usr/bin/env bash
set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
PROJECT_ROOT="$(cd "${SCRIPT_DIR}/.." && pwd)"

cd "${PROJECT_ROOT}"

if [[ ! -f .env ]]; then
  echo "Missing .env. Copy .env.example to .env and fill production values first."
  exit 1
fi

if docker compose version >/dev/null 2>&1; then
  COMPOSE_CMD=(docker compose)
elif command -v docker-compose >/dev/null 2>&1; then
  COMPOSE_CMD=(docker-compose)
else
  echo "Neither 'docker compose' nor 'docker-compose' is available."
  exit 1
fi

if [[ "$#" -gt 0 ]]; then
  SERVICES=("$@")
else
  SERVICES=(treehole-mysql treehole-api)
fi

"${COMPOSE_CMD[@]}" up -d --build "${SERVICES[@]}"
"${COMPOSE_CMD[@]}" ps

echo
echo "Deploy completed. Next run:"
echo "  ${PROJECT_ROOT}/scripts/smoke_test.sh http://del.social.meteor-x.com"
echo "  ${PROJECT_ROOT}/scripts/two_account_smoke.sh http://del.social.meteor-x.com"
