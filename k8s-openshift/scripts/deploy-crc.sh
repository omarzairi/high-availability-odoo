#!/usr/bin/env bash
set -euo pipefail

# Deploy FLY Transport ERP to CRC (CodeReady Containers) — validation environment.
# Prerequisites: CRC running, oc CLI logged in, image pushed to GHCR.

OVERLAY="$(dirname "$0")/../overlays/crc"
NAMESPACE="fly-erp"

echo "=== FLY Transport ERP — CRC Deployment ==="

if ! command -v oc &>/dev/null; then
    echo "ERROR: oc CLI not found. Run: eval \$(crc oc-env)"
    exit 1
fi

if ! oc whoami &>/dev/null; then
    echo "ERROR: Not logged in. Run: oc login -u kubeadmin https://api.crc.testing:6443"
    exit 1
fi

echo "[1/5] Applying Kustomize overlay..."
oc apply -k "$OVERLAY"

echo "[2/5] Waiting for PostgreSQL to be ready..."
oc rollout status statefulset/postgresql -n "$NAMESPACE" --timeout=120s

echo "[3/5] Waiting for Odoo deployment..."
oc rollout status deployment/odoo-web -n "$NAMESPACE" --timeout=180s

echo "[4/5] Waiting for Nginx deployment..."
oc rollout status deployment/nginx -n "$NAMESPACE" --timeout=60s

echo "[5/5] Validating deployment..."
echo ""
echo "--- Pods ---"
oc get pods -n "$NAMESPACE"
echo ""
echo "--- Services ---"
oc get svc -n "$NAMESPACE"
echo ""
echo "--- Routes ---"
oc get route -n "$NAMESPACE"
echo ""
echo "--- HPA ---"
oc get hpa -n "$NAMESPACE"
echo ""

ROUTE=$(oc get route fly-erp -n "$NAMESPACE" -o jsonpath='{.spec.host}' 2>/dev/null || echo "")
if [ -n "$ROUTE" ]; then
    echo "Application URL: https://$ROUTE"
else
    echo "WARNING: Route not found. Check: oc get route -n $NAMESPACE"
fi

echo ""
echo "=== CRC deployment complete ==="
