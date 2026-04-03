#!/bin/bash
# Odoo ERP restore: PostgreSQL dump + filestore
# Usage: ./scripts/restore.sh <db_dump_file> [filestore_tar]
# Example: ./scripts/restore.sh postgres/backups/odoo_20260403.dump backups/filestore_20260403.tar.gz

set -euo pipefail

PROJECT_DIR="$(cd "$(dirname "$0")/.." && pwd)"

if [ $# -lt 1 ]; then
    echo "Usage: $0 <db_dump_file> [filestore_tar]"
    echo ""
    echo "Available DB backups:"
    ls -1t "${PROJECT_DIR}/postgres/backups/"*.dump 2>/dev/null || echo "  (none)"
    echo ""
    echo "Available filestore backups:"
    ls -1t "${PROJECT_DIR}/backups/"filestore_*.tar.gz 2>/dev/null || echo "  (none)"
    exit 1
fi

DB_DUMP="$1"
FILESTORE_TAR="${2:-}"

if [ ! -f "$DB_DUMP" ]; then
    echo "ERROR: Dump file not found: ${DB_DUMP}"
    exit 1
fi

echo "=== Odoo ERP Restore ==="
echo "DB dump:    ${DB_DUMP}"
echo "Filestore:  ${FILESTORE_TAR:-none}"
echo ""
read -rp "This will OVERWRITE the current database. Continue? [y/N] " confirm
if [[ "$confirm" != [yY] ]]; then
    echo "Aborted."
    exit 0
fi

# 1. Stop Odoo (keep DB running)
echo "[1/4] Stopping Odoo..."
docker compose -f "${PROJECT_DIR}/docker-compose.yml" stop odoo

# 2. Restore database
echo "[2/4] Restoring PostgreSQL..."
docker compose -f "${PROJECT_DIR}/docker-compose.yml" \
    exec -T db bash -c "dropdb -U odoo --if-exists odoo && createdb -U odoo odoo"
docker compose -f "${PROJECT_DIR}/docker-compose.yml" \
    exec -T db pg_restore -U odoo -d odoo --no-owner < "$DB_DUMP"
echo "      Database restored."

# 3. Restore filestore
if [ -n "$FILESTORE_TAR" ] && [ -f "$FILESTORE_TAR" ]; then
    echo "[3/4] Restoring filestore..."
    rm -rf "${PROJECT_DIR}/data/filestore"
    tar xzf "$FILESTORE_TAR" -C "${PROJECT_DIR}/data/"
    echo "      Filestore restored."
else
    echo "[3/4] Skipping filestore restore."
fi

# 4. Restart Odoo
echo "[4/4] Starting Odoo..."
docker compose -f "${PROJECT_DIR}/docker-compose.yml" up -d odoo

echo "=== Restore complete ==="
