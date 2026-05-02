#!/usr/bin/env bash
# Update Argo CD (k3d) with fresh OpenShift token + API server after sandbox migration.
# Prereq: oc login to the NEW OpenShift; kubectl use-context k3d-argocd
#
# Usage:
#   export NEW_OPENSHIFT_SERVER='https://api.rm3.7wse.p1.openshiftapps.com:6443'
#   export TARGET_NAMESPACE='omarzairi1-dev'
#   ./scripts/update-argocd-openshift-cluster.sh
#
# Optional: SECRET_NAME=openshift-sandbox-cluster  ARGOCD_NS=argocd

set -euo pipefail

ARGOCD_NS="${ARGOCD_NS:-argocd}"
SECRET_NAME="${SECRET_NAME:-openshift-sandbox-cluster}"
NEW_OPENSHIFT_SERVER="${NEW_OPENSHIFT_SERVER:?Set NEW_OPENSHIFT_SERVER, e.g. https://api....openshiftapps.com:6443}"
TARGET_NAMESPACE="${TARGET_NAMESPACE:?Set TARGET_NAMESPACE, e.g. omarzairi1-dev}"

# Capture token while kubecontext points at OpenShift (before switching to k3d).
OC_TOKEN="$(oc whoami -t)"
if [[ -z "${OC_TOKEN}" ]]; then
  echo "ERROR: oc whoami -t is empty. Run: oc login --token=... --server=<OPENSHIFT_API>" >&2
  exit 1
fi

kubectl config use-context k3d-argocd

export OC_TOKEN
CONFIG_JSON=$(python3 -c "import json,os; print(json.dumps({'bearerToken':os.environ['OC_TOKEN'],'tlsClientConfig':{'insecure':True}}))")

kubectl -n "${ARGOCD_NS}" create secret generic "${SECRET_NAME}" \
  --from-literal=name=openshift-sandbox \
  --from-literal=server="${NEW_OPENSHIFT_SERVER}" \
  --from-literal=namespaces="${TARGET_NAMESPACE}" \
  --from-literal=config="${CONFIG_JSON}" \
  --dry-run=client -o yaml | kubectl apply -f -

kubectl -n "${ARGOCD_NS}" label secret "${SECRET_NAME}" argocd.argoproj.io/secret-type=cluster --overwrite

echo "Restarting application controller..."
kubectl -n "${ARGOCD_NS}" rollout restart statefulset/argocd-application-controller 2>/dev/null \
  || kubectl -n "${ARGOCD_NS}" rollout restart deployment/argocd-application-controller 2>/dev/null \
  || true

echo "Done. In Argo CD UI, set Application destination:"
echo "  server: ${NEW_OPENSHIFT_SERVER}"
echo "  namespace: ${TARGET_NAMESPACE}"
