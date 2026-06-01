#!/usr/bin/env bash
# Expose Argo CD (k3d NodePort) on all interfaces so Windows can use https://<VM-IP>:8080
# Requires: NodePort on argocd-server (443 -> 30443). Run: kubectl -n argocd get svc argocd-server
set -euo pipefail
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
CONTAINER="${K3D_SERVER_CONTAINER:-k3d-argocd-server-0}"
LISTEN="${ARGOCD_LAN_LISTEN:-0.0.0.0:8080}"
NODEPORT="${ARGOCD_NODEPORT:-30443}"

if ! docker inspect "$CONTAINER" &>/dev/null; then
  echo "ERROR: Docker container '$CONTAINER' not found. Set K3D_SERVER_CONTAINER." >&2
  exit 1
fi

IP="$(docker inspect "$CONTAINER" --format '{{range .NetworkSettings.Networks}}{{.IPAddress}}{{end}}')"
if [[ -z "$IP" ]]; then
  echo "ERROR: Could not read container IP for $CONTAINER" >&2
  exit 1
fi

echo "k3d server IP: $IP  NodePort: $NODEPORT  listen: $LISTEN"
exec python3 "$SCRIPT_DIR/argocd-k3d-lan-proxy.py" --listen "$LISTEN" --target "${IP}:${NODEPORT}"
