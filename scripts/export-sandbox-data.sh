#!/usr/bin/env bash
# Export PostgreSQL + Odoo filestore from a Developer Sandbox namespace.
#
# Prereq: oc login to SOURCE cluster
#
# Usage:
#   export SOURCE_NAMESPACE=omarzairi-dev
#   ./scripts/export-sandbox-data.sh
#
# Creates a dated directory under $PWD with odoo.dump + odoo-filestore/

set -euo pipefail

SOURCE_NAMESPACE="${SOURCE_NAMESPACE:?Set SOURCE_NAMESPACE}"

DIR="${EXPORT_DIR:-./sandbox-export-$(date +%Y%m%d-%H%M)}"
mkdir -p "${DIR}"
echo "Exporting to ${DIR}"

echo "[1/2] pg_dump from postgresql-0..."
oc exec -n "${SOURCE_NAMESPACE}" postgresql-0 -c postgresql -- \
  pg_dump -U odoo -Fc -d odoo -f /tmp/odoo.dump
oc cp "${SOURCE_NAMESPACE}/postgresql-0:/tmp/odoo.dump" "${DIR}/odoo.dump"

echo "[2/2] rsync Odoo filestore..."
ODOO_POD="$(oc get pod -n "${SOURCE_NAMESPACE}" \
  -l app.kubernetes.io/name=odoo,app.kubernetes.io/component=web \
  -o jsonpath='{.items[0].metadata.name}' 2>/dev/null || true)"
if [[ -z "${ODOO_POD}" ]]; then
  echo "WARNING: No Odoo pod found; skip filestore export."
else
  mkdir -p "${DIR}/odoo-filestore"
  oc rsync -n "${SOURCE_NAMESPACE}" "${ODOO_POD}:/var/lib/odoo/" "${DIR}/odoo-filestore/"
fi

echo "Done: ${DIR}"
ls -la "${DIR}"
