#!/usr/bin/env bash
set -euo pipefail

# Provision Azure Red Hat OpenShift (ARO) cluster for FLY Transport ERP production.
# Prerequisites: Azure CLI logged in, sufficient Azure subscription quotas.
#
# Customise the variables below before running.

RESOURCE_GROUP="fly-erp-rg"
CLUSTER_NAME="fly-erp-aro"
LOCATION="francecentral"
VNET_NAME="fly-erp-vnet"
MASTER_SUBNET="master-subnet"
WORKER_SUBNET="worker-subnet"
PULL_SECRET_FILE="${PULL_SECRET_FILE:-}"

echo "=== ARO Cluster Provisioning ==="

if ! command -v az &>/dev/null; then
    echo "ERROR: Azure CLI (az) not found."
    exit 1
fi

if ! az account show &>/dev/null; then
    echo "ERROR: Not logged in to Azure. Run: az login"
    exit 1
fi

echo "[1/6] Registering providers..."
az provider register -n Microsoft.RedHatOpenShift --wait
az provider register -n Microsoft.Compute --wait
az provider register -n Microsoft.Storage --wait

echo "[2/6] Creating resource group..."
az group create --name "$RESOURCE_GROUP" --location "$LOCATION"

echo "[3/6] Creating virtual network..."
az network vnet create \
    --resource-group "$RESOURCE_GROUP" \
    --name "$VNET_NAME" \
    --address-prefixes 10.0.0.0/22

az network vnet subnet create \
    --resource-group "$RESOURCE_GROUP" \
    --vnet-name "$VNET_NAME" \
    --name "$MASTER_SUBNET" \
    --address-prefixes 10.0.0.0/23

az network vnet subnet create \
    --resource-group "$RESOURCE_GROUP" \
    --vnet-name "$VNET_NAME" \
    --name "$WORKER_SUBNET" \
    --address-prefixes 10.0.2.0/23

echo "[4/6] Disabling subnet private endpoint policies..."
az network vnet subnet update \
    --resource-group "$RESOURCE_GROUP" \
    --vnet-name "$VNET_NAME" \
    --name "$MASTER_SUBNET" \
    --disable-private-link-service-network-policies true

echo "[5/6] Creating ARO cluster (this takes ~35 minutes)..."
CREATE_ARGS=(
    --resource-group "$RESOURCE_GROUP"
    --name "$CLUSTER_NAME"
    --vnet "$VNET_NAME"
    --master-subnet "$MASTER_SUBNET"
    --worker-subnet "$WORKER_SUBNET"
    --worker-count 3
    --worker-vm-size Standard_D4s_v3
)
if [ -n "$PULL_SECRET_FILE" ] && [ -f "$PULL_SECRET_FILE" ]; then
    CREATE_ARGS+=(--pull-secret "@${PULL_SECRET_FILE}")
fi
az aro create "${CREATE_ARGS[@]}"

echo "[6/6] Retrieving credentials..."
API_URL=$(az aro show --resource-group "$RESOURCE_GROUP" --name "$CLUSTER_NAME" --query "apiserverProfile.url" -o tsv)
CONSOLE_URL=$(az aro show --resource-group "$RESOURCE_GROUP" --name "$CLUSTER_NAME" --query "consoleProfile.url" -o tsv)
CREDS=$(az aro list-credentials --resource-group "$RESOURCE_GROUP" --name "$CLUSTER_NAME")
KUBE_USER=$(echo "$CREDS" | jq -r '.kubeadminUsername')
KUBE_PASS=$(echo "$CREDS" | jq -r '.kubeadminPassword')

echo ""
echo "=== ARO Cluster Ready ==="
echo "API Server:  $API_URL"
echo "Console:     $CONSOLE_URL"
echo "Username:    $KUBE_USER"
echo "Password:    $KUBE_PASS"
echo ""
echo "Login:       oc login $API_URL -u $KUBE_USER -p $KUBE_PASS"
echo ""
echo "Next steps:"
echo "  1. oc login $API_URL -u $KUBE_USER -p $KUBE_PASS"
echo "  2. Update overlays/aro/patch-secret.yaml with production secrets"
echo "  3. oc apply -k k8s-openshift/overlays/aro/"
echo "  4. bash argocd/install.sh"
echo "  5. oc apply -f argocd/app-production.yaml"
