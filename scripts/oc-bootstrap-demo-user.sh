#!/usr/bin/env bash
# Bootstrap demo user on sandbox Odoo (requires oc logged into OpenShift).
# Usage: ./scripts/oc-bootstrap-demo-user.sh [pod-or-deploy/name]
set -euo pipefail
NS="${OPENSHIFT_NS:-omarzairi1-dev}"
TARGET="${1:-deploy/odoo-web}"
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"

echo "Using namespace=$NS target=$TARGET"
cat "${SCRIPT_DIR}/odoo-shell-demo-user.py" | oc -n "$NS" exec -i "$TARGET" -c odoo -- \
  sh -c 'odoo shell -d odoo -c /etc/odoo/odoo.conf --no-http -w "$PASSWORD"'
echo "Done."
