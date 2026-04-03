# OpenShift / Kubernetes Manifests — FLY Transport ERP

## Directory Structure

```
k8s-openshift/
├── base/                      # Shared manifests for all environments
│   ├── kustomization.yaml
│   ├── namespace.yaml
│   ├── secret.yaml
│   ├── configmap-odoo.yaml
│   ├── configmap-nginx.yaml
│   ├── pvc-postgresql.yaml
│   ├── pvc-odoo-filestore.yaml
│   ├── statefulset-postgresql.yaml
│   ├── deployment-odoo.yaml
│   ├── deployment-nginx.yaml
│   ├── service-postgresql.yaml
│   ├── service-odoo.yaml
│   ├── service-nginx.yaml
│   ├── hpa-odoo.yaml
│   └── networkpolicy.yaml
├── overlays/
│   ├── crc/                   # CRC (CodeReady Containers) — Validation
│   │   ├── kustomization.yaml
│   │   ├── route.yaml
│   │   ├── patch-odoo-replicas.yaml
│   │   ├── patch-hpa.yaml
│   │   ├── patch-resources.yaml
│   │   └── patch-secret.yaml
│   └── aro/                   # ARO (Azure Red Hat OpenShift) — Production
│       ├── kustomization.yaml
│       ├── route.yaml
│       ├── patch-odoo-replicas.yaml
│       ├── patch-hpa.yaml
│       ├── patch-storage.yaml
│       └── patch-secret.yaml
└── scripts/
    └── deploy-crc.sh
```

## Architecture

- **PostgreSQL**: StatefulSet with PVC (single replica, data persistence)
- **Odoo**: Deployment with HPA (scales 2–6 pods in base, tuned per overlay)
- **Nginx**: Deployment (reverse proxy, websocket support, rate limiting)
- **Networking**: NetworkPolicies restrict pod-to-pod traffic (nginx→odoo→postgresql)
- **TLS**: OpenShift Route with edge termination (TLS handled by the router)

## Deploy to CRC (Validation)

### Prerequisites

1. CRC installed and running on your Windows host:
   ```powershell
   crc start
   eval $(crc oc-env)
   oc login -u kubeadmin https://api.crc.testing:6443
   ```

2. Push the Odoo Docker image to GHCR:
   ```bash
   docker login ghcr.io -u zairiomar
   docker tag odoo-erp-odoo ghcr.io/zairiomar/fly-erp-odoo:validation
   docker push ghcr.io/zairiomar/fly-erp-odoo:validation
   ```

### Deploy

```bash
oc apply -k k8s-openshift/overlays/crc/
```

### Validate Horizontal Scaling (CA-04)

```bash
# Check HPA status
oc get hpa -n fly-erp

# Generate load to trigger scaling
oc run load-test --rm -i --tty --image=busybox -- sh -c \
  "while true; do wget -q -O- http://nginx:8080/web/health; done"

# Watch pods scale
oc get pods -n fly-erp -w
```

### Access the Application

```bash
oc get route -n fly-erp
# Open: https://fly-erp.apps-crc.testing
```

## Deploy to ARO (Production)

### Prerequisites

1. ARO cluster provisioned on Azure
2. `oc` CLI logged in to the ARO cluster
3. Production secrets updated in `overlays/aro/patch-secret.yaml`
4. Image tagged and pushed as `production`:
   ```bash
   docker tag odoo-erp-odoo ghcr.io/zairiomar/fly-erp-odoo:production
   docker push ghcr.io/zairiomar/fly-erp-odoo:production
   ```

### Deploy

```bash
oc apply -k k8s-openshift/overlays/aro/
```

### Production Checklist

- [ ] Replace placeholder secrets with real production passwords
- [ ] Configure DNS for `fly-erp.apps.aro.fly-transport.com`
- [ ] Verify PVC storage classes match ARO available classes
- [ ] Set up image pull secrets for GHCR on ARO
- [ ] Consider SealedSecrets or External Secrets Operator for secret management
