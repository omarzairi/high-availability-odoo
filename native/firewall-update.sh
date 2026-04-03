#!/bin/bash
# Update firewalld rules: remove direct Odoo/Postgres ports, keep only HTTP/HTTPS/SSH
# Run as root: sudo bash scripts/firewall-update.sh

set -euo pipefail

echo "=== Updating firewall rules for reverse-proxy setup ==="

# Remove ports that should no longer be exposed (traffic goes through nginx)
firewall-cmd --zone=hardened --remove-port=8069/tcp --permanent 2>/dev/null || true
firewall-cmd --zone=hardened --remove-port=8072/tcp --permanent 2>/dev/null || true
firewall-cmd --zone=hardened --remove-port=5432/tcp --permanent 2>/dev/null || true

firewall-cmd --reload

echo "=== Current rules ==="
firewall-cmd --zone=hardened --list-all

echo "=== Done. Only SSH (22), HTTP (80), HTTPS (443) should be open ==="
