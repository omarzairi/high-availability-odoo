# Argo CD — GitOps for FLY Transport ERP

## Overview

Argo CD provides GitOps-based continuous deployment. When manifests change in the
`k8s-openshift/` directory on the `main` branch, Argo CD automatically syncs
the cluster state to match.

## Components

| File | Purpose |
|------|---------|
| `install.sh` | Installs Argo CD on the target OpenShift cluster |
| `project.yaml` | AppProject restricting source repo and target namespace |
| `app-validation.yaml` | Application CRD for CRC (validation environment) |
| `app-production.yaml` | Application CRD for ARO (production environment) |

## Setup

### 1. Install Argo CD

```bash
# Log in to OpenShift
oc login -u kubeadmin https://api.crc.testing:6443

# Install
bash argocd/install.sh
```

### 2. Apply Project and Applications

```bash
oc apply -f argocd/project.yaml
oc apply -f argocd/app-validation.yaml     # For CRC
# oc apply -f argocd/app-production.yaml   # For ARO (when ready)
```

### 3. GitOps Workflow

The CI/CD flow is:

```
git push → GitHub Actions (build + test + push image)
                ↓
         GHCR image updated
                ↓
         Argo CD detects manifest changes → syncs cluster
```

#### Tag Promotion Flow

1. **develop** branch → builds `develop` tag on GHCR
2. **main** branch → builds `main` + `latest` tags
3. Manual **Promote** workflow → tags image as `validation` or `production`
4. Update the Kustomize image tag in the overlay → Argo CD syncs

## Sync Policies

- **Validation**: Auto-sync with self-heal and prune
- **Production**: Auto-sync with self-heal and prune (consider disabling auto-sync and using manual sync for production in high-stakes environments)

## Monitoring

```bash
# Check sync status
argocd app list
argocd app get fly-erp-validation

# Force manual sync
argocd app sync fly-erp-validation
```
