#!/bin/bash
# Deploy/redeploy Odoo ERP stack
# Rebuilds images, recreates changed containers, zero-downtime for DB
# Usage: ./scripts/deploy.sh [--force-rebuild]

set -euo pipefail

PROJECT_DIR="$(cd "$(dirname "$0")/.." && pwd)"
COMPOSE="docker compose -f ${PROJECT_DIR}/docker-compose.yml"
FORCE_REBUILD=""

if [[ "${1:-}" == "--force-rebuild" ]]; then
    FORCE_REBUILD="--no-cache"
fi

echo "=== Odoo ERP Deploy ==="
echo "Project: ${PROJECT_DIR}"
echo ""

# 1. Pre-flight: run backup before deploy
echo "[1/5] Running pre-deploy backup..."
bash "${PROJECT_DIR}/scripts/backup.sh" 7

# 2. Build new images
echo ""
echo "[2/5] Building images..."
$COMPOSE build $FORCE_REBUILD

# 3. Recreate only changed containers (DB stays up if unchanged)
echo ""
echo "[3/5] Updating containers..."
$COMPOSE up -d --remove-orphans

# 4. Wait for health checks
echo ""
echo "[4/5] Waiting for services to be healthy..."
for i in $(seq 1 30); do
    if $COMPOSE ps --format json 2>/dev/null | python3 -c "
import sys, json
data = [json.loads(l) for l in sys.stdin if l.strip()]
unhealthy = [s['Name'] for s in data if 'unhealthy' in s.get('Health', '')]
starting = [s['Name'] for s in data if 'starting' in s.get('Health', '')]
if unhealthy:
    print(f'Unhealthy: {unhealthy}')
    sys.exit(1)
if starting:
    print(f'Starting: {starting}... ({i}/30)')
    sys.exit(2)
print('All services healthy.')
sys.exit(0)
" 2>/dev/null; then
        break
    fi
    rc=$?
    if [ $rc -eq 1 ]; then
        echo "WARNING: Unhealthy service detected. Check logs."
        $COMPOSE ps
        exit 1
    fi
    sleep 5
done

# 5. Summary
echo ""
echo "[5/5] Deploy complete."
$COMPOSE ps
echo ""
echo "=== Done ==="
