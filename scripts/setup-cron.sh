#!/bin/bash
# Install cron job for daily Odoo backups at 2:00 AM
# Run as the user that runs docker compose (e.g., deez)

set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "$0")" && pwd)"
BACKUP_SCRIPT="${SCRIPT_DIR}/backup.sh"
CRON_LINE="0 2 * * * ${BACKUP_SCRIPT} 7 >> /var/log/odoo-backup.log 2>&1"

if crontab -l 2>/dev/null | grep -qF "$BACKUP_SCRIPT"; then
    echo "Cron job already installed."
else
    (crontab -l 2>/dev/null; echo "$CRON_LINE") | crontab -
    echo "Cron job installed: daily backup at 02:00, keeping 7 backups."
fi

echo "Current crontab:"
crontab -l
