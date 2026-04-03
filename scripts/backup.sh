#!/bin/bash
# Odoo ERP backup: PostgreSQL dump + filestore
# Usage: ./scripts/backup.sh [retention_count]
# Default retention: 7 backups

set -euo pipefail

PROJECT_DIR="$(cd "$(dirname "$0")/.." && pwd)"
BACKUP_DIR="${PROJECT_DIR}/backups"
DB_BACKUP_DIR="${PROJECT_DIR}/postgres/backups"
TIMESTAMP=$(date +%Y%m%d_%H%M%S)
RETENTION=${1:-7}

mkdir -p "$BACKUP_DIR" "$DB_BACKUP_DIR"

echo "=== Odoo ERP Backup - ${TIMESTAMP} ==="

# 1. PostgreSQL dump
echo "[1/3] Dumping PostgreSQL..."
docker compose -f "${PROJECT_DIR}/docker-compose.yml" \
    exec -T db pg_dump -U odoo -Fc odoo \
    > "${DB_BACKUP_DIR}/odoo_${TIMESTAMP}.dump"
echo "      -> ${DB_BACKUP_DIR}/odoo_${TIMESTAMP}.dump"

# 2. Filestore backup
echo "[2/3] Backing up filestore..."
if [ -d "${PROJECT_DIR}/data/filestore" ]; then
    tar czf "${BACKUP_DIR}/filestore_${TIMESTAMP}.tar.gz" \
        -C "${PROJECT_DIR}/data" filestore
    echo "      -> ${BACKUP_DIR}/filestore_${TIMESTAMP}.tar.gz"
else
    echo "      -> No filestore found, skipping"
fi

# 3. Retention cleanup
echo "[3/3] Cleaning old backups (keeping last ${RETENTION})..."
cleanup_old() {
    local dir="$1" pattern="$2"
    local count
    count=$(find "$dir" -maxdepth 1 -name "$pattern" 2>/dev/null | wc -l)
    if [ "$count" -gt "$RETENTION" ]; then
        find "$dir" -maxdepth 1 -name "$pattern" -printf '%T@ %p\n' \
            | sort -n | head -n $((count - RETENTION)) | cut -d' ' -f2- \
            | xargs rm -f
        echo "      Removed $((count - RETENTION)) old files matching ${pattern}"
    fi
}

cleanup_old "$DB_BACKUP_DIR" "odoo_*.dump"
cleanup_old "$BACKUP_DIR" "filestore_*.tar.gz"

echo "=== Backup complete ==="
