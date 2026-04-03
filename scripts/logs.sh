#!/bin/bash
# Tail logs from all Odoo ERP services
# Usage: ./scripts/logs.sh [service]
# Examples:
#   ./scripts/logs.sh           # all services
#   ./scripts/logs.sh odoo      # odoo only
#   ./scripts/logs.sh db        # postgres only
#   ./scripts/logs.sh nginx     # nginx only

set -euo pipefail

PROJECT_DIR="$(cd "$(dirname "$0")/.." && pwd)"
SERVICE="${1:-}"

if [ -n "$SERVICE" ]; then
    docker compose -f "${PROJECT_DIR}/docker-compose.yml" logs -f --tail=100 "$SERVICE"
else
    docker compose -f "${PROJECT_DIR}/docker-compose.yml" logs -f --tail=50
fi
