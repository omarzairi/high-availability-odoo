#!/usr/bin/env bash
set -euo pipefail

# Deploy FLY Transport ERP to ARO (Azure Red Hat OpenShift) — production environment.
# Prerequisites: oc CLI logged in to ARO, image pushed with :production tag.

OVERLAY="$(dirname "$0")/../overlays/aro"
NAMESPACE="fly-erp"

echo "=== FLY Transport ERP — ARO Production Deployment ==="

if ! command -v oc &>/dev/null; then
    echo "ERROR: oc CLI not found."
    exit 1
fi

if ! oc whoami &>/dev/null; then
    echo "ERROR: Not logged in to OpenShift."
    exit 1
fi

echo "[1/6] Creating GHCR pull secret..."
if ! oc get secret ghcr-pull-secret -n "$NAMESPACE" &>/dev/null; then
    echo "Creating pull secret for GHCR..."
    echo "Enter your GitHub Personal Access Token (with packages:read scope):"
    read -rs GITHUB_TOKEN
    oc create secret docker-registry ghcr-pull-secret \
        --docker-server=ghcr.io \
        --docker-username=zairiomar \
        --docker-password="$GITHUB_TOKEN" \
        -n "$NAMESPACE" || true
    oc secrets link default ghcr-pull-secret --for=pull -n "$NAMESPACE" || true
else
    echo "GHCR pull secret already exists."
fi

echo "[2/6] Applying Kustomize overlay..."
oc apply -k "$OVERLAY"

echo "[3/6] Waiting for PostgreSQL..."
oc rollout status statefulset/postgresql -n "$NAMESPACE" --timeout=180s

echo "[4/6] Waiting for Odoo deployment..."
oc rollout status deployment/odoo-web -n "$NAMESPACE" --timeout=300s

echo "[5/6] Waiting for Nginx..."
oc rollout status deployment/nginx -n "$NAMESPACE" --timeout=60s

echo "[6/6] Deployment summary..."
echo ""
echo "--- Pods ---"
oc get pods -n "$NAMESPACE"
echo ""
echo "--- HPA ---"
oc get hpa -n "$NAMESPACE"
echo ""
echo "--- Route ---"
oc get route -n "$NAMESPACE"

ROUTE=$(oc get route fly-erp -n "$NAMESPACE" -o jsonpath='{.spec.host}' 2>/dev/null || echo "")
echo ""
if [ -n "$ROUTE" ]; then
    echo "Production URL: https://$ROUTE"
else
    echo "WARNING: Route not found."
fi

echo ""
echo "=== ARO production deployment complete ==="
