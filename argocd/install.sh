#!/usr/bin/env bash
set -euo pipefail

# Install Argo CD on an OpenShift cluster.
# Run with: oc CLI logged in to the target cluster.

ARGOCD_NS="argocd"
ARGOCD_VERSION="v2.12.6"

echo "=== Argo CD Installation ==="

if ! oc whoami &>/dev/null; then
    echo "ERROR: Not logged in to OpenShift."
    exit 1
fi

echo "[1/4] Creating namespace..."
oc create namespace "$ARGOCD_NS" --dry-run=client -o yaml | oc apply -f -

echo "[2/4] Installing Argo CD ${ARGOCD_VERSION}..."
oc apply -n "$ARGOCD_NS" \
    -f "https://raw.githubusercontent.com/argoproj/argo-cd/${ARGOCD_VERSION}/manifests/install.yaml"

echo "[3/4] Waiting for Argo CD server..."
oc rollout status deployment/argocd-server -n "$ARGOCD_NS" --timeout=180s

echo "[4/4] Creating OpenShift Route..."
oc create route passthrough argocd-server \
    --service=argocd-server \
    --port=https \
    -n "$ARGOCD_NS" \
    --dry-run=client -o yaml | oc apply -f -

ROUTE=$(oc get route argocd-server -n "$ARGOCD_NS" -o jsonpath='{.spec.host}' 2>/dev/null || echo "")
PASS=$(oc get secret argocd-initial-admin-secret -n "$ARGOCD_NS" -o jsonpath='{.data.password}' 2>/dev/null | base64 -d || echo "")

echo ""
echo "=== Argo CD Installed ==="
echo "URL:      https://$ROUTE"
echo "User:     admin"
echo "Password: $PASS"
echo ""
echo "Next: apply Application CRDs from argocd/ directory"
