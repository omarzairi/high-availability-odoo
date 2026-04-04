# Deployment Guide — FLY Transport ERP

**Project:** FLY Transport ERP
**Author:** Omar Zairi
**Date:** April 2026

---

## Table of Contents

1. [Prerequisites](#1-prerequisites)
2. [Development Environment (Docker Compose)](#2-development-environment-docker-compose)
3. [Validation Environment (CRC / OpenShift)](#3-validation-environment-crc--openshift)
4. [Production Environment (ARO)](#4-production-environment-aro)
5. [CI/CD Pipeline](#5-cicd-pipeline)
6. [Monitoring](#6-monitoring)
7. [Backup and Restore](#7-backup-and-restore)
8. [Troubleshooting](#8-troubleshooting)

---

## 1. Prerequisites

### Development VM (Rocky Linux)

| Requirement | Version |
|-------------|---------|
| Rocky Linux | 9.6+ |
| Docker CE | 24+ |
| Docker Compose | v2+ |
| Git | 2.x |
| OpenSSL | 3.x |

### CRC (Validation)

| Requirement | Version |
|-------------|---------|
| CRC (CodeReady Containers) | 2.x |
| oc CLI | 4.x |
| 16GB RAM minimum | — |

### ARO (Production)

| Requirement | Version |
|-------------|---------|
| Azure CLI | 2.x |
| oc CLI | 4.x |
| Azure subscription | With ARO quotas |

---

## 2. Development Environment (Docker Compose)

### 2.1 Initial Setup

```bash
# Clone the repository
git clone https://github.com/omarzairi/high-availability-odoo.git
cd odoo-erp

# Create environment file
cp .env.example .env
# Edit .env with strong passwords:
#   POSTGRES_PASSWORD=<generate with: openssl rand -base64 32>
#   ODOO_ADMIN_PASSWD=<generate with: openssl rand -base64 32>

# Update config/odoo.conf to match .env passwords
vim config/odoo.conf
```

### 2.2 TLS Certificate Setup

```bash
# Generate internal CA
openssl genrsa -out nginx/certs/fly-ca.key 4096
openssl req -x509 -new -nodes -key nginx/certs/fly-ca.key \
    -sha256 -days 1825 -out nginx/certs/fly-ca.crt \
    -subj "/C=TN/ST=Tunis/O=FLY/CN=FLY Internal CA"

# Generate server certificate (update SANs for your environment)
openssl genrsa -out nginx/certs/odoo.key 2048
openssl req -new -key nginx/certs/odoo.key \
    -subj "/C=TN/ST=Tunis/O=FLY/CN=fly-erp" | \
openssl x509 -req -CA nginx/certs/fly-ca.crt -CAkey nginx/certs/fly-ca.key \
    -CAcreateserial -days 365 -sha256 \
    -extfile <(printf "[v3_req]\nsubjectAltName=DNS:fly-erp,DNS:localhost,IP:192.168.74.128") \
    -out nginx/certs/odoo.crt

# Install CA on Windows clients: import fly-ca.crt as Trusted Root CA
```

### 2.3 Start the Stack

```bash
docker compose up -d

# Verify all containers are healthy
docker compose ps

# Run integration tests
bash scripts/integration_test.sh
```

### 2.4 Install Modules and Seed Data

```bash
# Install core Odoo modules
cat scripts/install_modules.py | docker compose exec -T odoo python3

# Install custom transport module
cat scripts/install_transport.py | docker compose exec -T odoo python3

# Seed demo data
cat scripts/seed_demo.py | docker compose exec -T odoo python3
```

### 2.5 Access

| URL | Purpose |
|-----|---------|
| `https://192.168.74.128` | Odoo Web Client |
| `https://fly-erp` (if DNS/hosts configured) | Odoo Web Client |

Default admin credentials are set during Odoo initialization.

---

## 3. Validation Environment (CRC / OpenShift)

### 3.1 CRC Setup

```powershell
# On Windows host
crc setup
crc start --memory 16384 --cpus 6
eval $(crc oc-env)
oc login -u kubeadmin https://api.crc.testing:6443
```

### 3.2 Push Docker Image

```bash
# On the Rocky Linux VM
docker login ghcr.io -u omarzairi
docker tag odoo-erp-odoo ghcr.io/omarzairi/fly-erp-odoo:validation
docker push ghcr.io/omarzairi/fly-erp-odoo:validation
```

### 3.3 Deploy

```bash
# Apply CRC overlay
oc apply -k k8s-openshift/overlays/crc/

# Or use the deployment script
bash k8s-openshift/scripts/deploy-crc.sh
```

### 3.4 Validate

```bash
# Check all pods
oc get pods -n fly-erp

# Check HPA
oc get hpa -n fly-erp

# Access via Route
oc get route -n fly-erp
```

---

## 4. Production Environment (ARO)

### 4.1 Provision ARO Cluster

```bash
# Run the provisioning script
bash k8s-openshift/scripts/provision-aro.sh
```

### 4.2 Configure Production

1. Update `k8s-openshift/overlays/aro/patch-secret.yaml` with production passwords
2. Push production image:
   ```bash
   docker tag odoo-erp-odoo ghcr.io/omarzairi/fly-erp-odoo:production
   docker push ghcr.io/omarzairi/fly-erp-odoo:production
   ```

### 4.3 Deploy

```bash
bash k8s-openshift/scripts/deploy-aro.sh
```

### 4.4 Post-Deployment

- Configure DNS for the Route hostname
- Verify TLS certificate
- Set up image pull secrets for GHCR
- Install Argo CD for GitOps management

---

## 5. CI/CD Pipeline

### 5.1 GitHub Actions

The CI pipeline (`.github/workflows/ci.yaml`) runs on every push:

1. **Lint**: Hadolint (Dockerfile), ShellCheck (scripts), Flake8 (Python), Kustomize validation
2. **Build & Test**: Build image, start stack, run integration tests
3. **Push**: Tag and push image to GHCR (on main/develop branches only)

### 5.2 Image Promotion

Use the manual **Promote Image** workflow (`.github/workflows/promote.yaml`):

```
Source tag: main → Target: validation
Source tag: main → Target: production
```

### 5.3 Argo CD GitOps

```bash
# Install Argo CD on the cluster
bash argocd/install.sh

# Apply project and applications
oc apply -f argocd/project.yaml
oc apply -f argocd/app-validation.yaml
```

Argo CD will automatically sync cluster state with the Git repository.

---

## 6. Monitoring

### 6.1 Docker Compose (Development)

```bash
cd monitoring/docker
docker compose -f docker-compose.monitoring.yaml up -d
```

Access Grafana at `http://localhost:3000`.

### 6.2 OpenShift

```bash
oc apply -k monitoring/k8s/
oc expose svc/grafana -n fly-erp
```

---

## 7. Backup and Restore

### Create Backup

```bash
bash scripts/backup.sh
```

Creates a timestamped backup in `postgres/backups/`.

### Restore from Backup

```bash
bash scripts/restore.sh <backup-file>
```

### Automated Backups

```bash
bash scripts/setup-cron.sh
```

Configures daily backups via cron.

---

## 8. Troubleshooting

### Container Won't Start

```bash
docker compose logs odoo    # Check Odoo logs
docker compose logs db      # Check PostgreSQL logs
docker compose logs nginx   # Check Nginx logs
```

### Permission Errors

```bash
# Fix Odoo filestore permissions
docker compose exec -T -u 0 odoo bash -c "chown -R odoo:odoo /var/lib/odoo /var/log/odoo"
docker compose restart odoo
```

### Database Connection Issues

```bash
# Verify PostgreSQL is accepting connections
docker compose exec -T db pg_isready -U odoo -d odoo

# Check password matches .env
docker compose exec -T db psql -U odoo -d odoo -c "SELECT 1;"
```

### Module Not Found

```bash
# Ensure module is in addons directory
ls addons/

# Ensure permissions are correct
chmod -R o+rX addons/

# Restart Odoo to rescan addons
docker compose restart odoo
```

### MFA Issues

```bash
# Reset a user's MFA via database
docker compose exec -T db psql -U odoo -d odoo -c \
  "DELETE FROM auth_totp_device WHERE user_id = (SELECT id FROM res_users WHERE login='user@example.com');"
```
