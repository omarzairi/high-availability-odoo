#!/bin/bash
set -euo pipefail

NAMESPACE="omarzairi1-dev"
OVERLAY_DIR="$(cd "$(dirname "$0")/../overlays/sandbox" && pwd)"
GHCR_USER="${GHCR_USER:-omarzairi}"
GHCR_TOKEN="${GHCR_TOKEN:?Set GHCR_TOKEN to a GitHub PAT with read:packages scope}"

echo "=== FLY Transport ERP - Red Hat Developer Sandbox Deployment ==="
echo "Namespace: ${NAMESPACE}"
echo ""

echo "[1/5] Verifying oc login..."
oc whoami || { echo "ERROR: Not logged in. Run: oc login --token=... --server=..."; exit 1; }
oc project "${NAMESPACE}" 2>/dev/null || { echo "ERROR: Cannot switch to ${NAMESPACE}"; exit 1; }
echo ""

echo "[2/5] Creating GHCR pull secret..."
oc create secret docker-registry ghcr-pull-secret \
  --docker-server=ghcr.io \
  --docker-username="${GHCR_USER}" \
  --docker-password="${GHCR_TOKEN}" \
  --docker-email="${GHCR_USER}@users.noreply.github.com" \
  -n "${NAMESPACE}" --dry-run=client -o yaml | oc apply -f -

oc secrets link default ghcr-pull-secret --for=pull -n "${NAMESPACE}" 2>/dev/null || true
echo ""

echo "[3/5] Applying Kustomize manifests..."
oc apply -k "${OVERLAY_DIR}" -n "${NAMESPACE}"
echo ""

echo "[4/5] Waiting for rollouts..."
echo "  Waiting for PostgreSQL..."
oc rollout status statefulset/postgresql -n "${NAMESPACE}" --timeout=300s || true
echo "  Waiting for Odoo..."
oc rollout status deployment/odoo-web -n "${NAMESPACE}" --timeout=300s || true
echo "  Waiting for Nginx..."
oc rollout status deployment/nginx -n "${NAMESPACE}" --timeout=120s || true
echo ""

echo "[5/5] Getting route URL..."
ROUTE_URL=$(oc get route fly-erp -n "${NAMESPACE}" -o jsonpath='{.spec.host}' 2>/dev/null || echo "")
if [ -n "${ROUTE_URL}" ]; then
  echo ""
  echo "=========================================="
  echo "  FLY Transport ERP is available at:"
  echo "  https://${ROUTE_URL}"
  echo "=========================================="
else
  echo "WARNING: Route not found yet. Check with: oc get routes -n ${NAMESPACE}"
fi

echo ""
echo "Pod status:"
oc get pods -n "${NAMESPACE}"
echo ""
echo "Services:"
oc get svc -n "${NAMESPACE}"
