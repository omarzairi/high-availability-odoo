# FLY Transport ERP

Containerized high-availability Odoo 17 ERP for a Tunisian transport company. Features custom transport management, MFA enforcement, TLS reverse proxy, GitOps CI/CD, and multi-environment deployment across Docker Compose, OpenShift CRC, and Azure Red Hat OpenShift (ARO).

## Architecture

```
Client ──HTTPS──▶ Nginx (TLS) ──▶ Odoo 17 ──▶ PostgreSQL 15
                       │                │
                       │        ┌───────┘
                       ▼        ▼
                  Websocket   Filestore
                  (:8072)     (PVC/Volume)
```

### Three Environments

| Environment | Platform | Manifests |
|-------------|----------|-----------|
| Development | Docker Compose on Rocky Linux | `docker-compose.yml` |
| Validation  | CRC (CodeReady Containers)    | `k8s-openshift/overlays/crc/` |
| Production  | ARO (Azure Red Hat OpenShift) | `k8s-openshift/overlays/aro/` |

## Project Structure

```
odoo-erp/
├── docker/                  # Dockerfiles
│   └── odoo/Dockerfile
├── k8s-openshift/           # OpenShift/K8s manifests (Kustomize)
│   ├── base/                # Shared manifests
│   ├── overlays/crc/        # CRC validation overlay
│   └── overlays/aro/        # ARO production overlay
├── argocd/                  # Argo CD Application CRDs + install
├── monitoring/              # Loki + Promtail + Prometheus + Grafana
│   ├── docker/              # Docker Compose monitoring stack
│   └── k8s/                 # Kubernetes monitoring manifests
├── config/                  # Odoo server configuration
├── nginx/                   # Reverse proxy config + TLS certs
├── native/                  # Native systemd/firewall configs
├── transport-module/        # Custom transport management module
├── mfa-module/              # MFA enforcement module
├── theme-module/            # FLY brand theme (teal + black)
├── scripts/                 # Automation scripts
├── docs/                    # Documentation
│   ├── deployment-guide.md  # Full deployment guide
│   ├── security-audit.md    # Security audit report
│   ├── test-report.md       # Test and validation report
│   ├── mfa-user-guide.md    # End-user MFA guide
│   └── diagrams/            # Architecture and flow diagrams
├── .github/workflows/       # GitHub Actions CI/CD
│   ├── ci.yaml              # Build, test, push
│   └── promote.yaml         # Tag promotion
├── docker-compose.yml
├── .env.example
└── .gitignore
```

## Quick Start (Development)

```bash
# 1. Configure
cp .env.example .env
# Edit .env with strong passwords (openssl rand -base64 32)
# Update config/odoo.conf db_password and admin_passwd to match

# 2. Build and start
docker compose up -d --build

# 3. Run integration tests
bash scripts/integration_test.sh

# 4. Access at https://<VM-IP>
```

## Custom Modules

| Module | Description |
|--------|-------------|
| `transport_management` | Route planning, delivery orders, fuel logging, driver assignment |
| `mfa_auth` | Enforces TOTP setup for all internal users |
| `fly_theme` | FLY brand colors (teal/black) on backend and login page |

## CI/CD Pipeline

```
git push → GitHub Actions (lint → build → test → push to GHCR)
                                ↓
                         Argo CD (GitOps sync to CRC/ARO)
```

- **CI**: `.github/workflows/ci.yaml` — Hadolint, ShellCheck, Flake8, Kustomize validation, Docker build, integration tests, GHCR push
- **Promotion**: `.github/workflows/promote.yaml` — Manual tag promotion (main → validation → production)
- **GitOps**: `argocd/` — Argo CD Application CRDs with auto-sync and self-heal

## Monitoring (CA-06)

Centralized logging with Loki + Promtail + Grafana. Pre-built dashboard for Odoo logs, Nginx access, and error rates.

```bash
# Docker Compose
cd monitoring/docker && docker compose -f docker-compose.monitoring.yaml up -d

# OpenShift
oc apply -k monitoring/k8s/
```

## Security

- Rocky Linux hardened: SELinux enforcing, firewalld, Fail2ban, AIDE, auditd
- TLS 1.2/1.3 with internal CA and HSTS
- Non-root containers with `no-new-privileges`
- MFA enforcement for all users
- Network policies restrict pod-to-pod traffic
- Rate limiting on login and general endpoints
- Security headers: X-Frame-Options, X-Content-Type-Options, HSTS, X-XSS-Protection

See `docs/security-audit.md` for the full security audit.

## Documentation

| Document | Path |
|----------|------|
| Deployment Guide | `docs/deployment-guide.md` |
| Security Audit | `docs/security-audit.md` |
| Test Report | `docs/test-report.md` |
| MFA User Guide | `docs/mfa-user-guide.md` |
| Architecture Diagrams | `docs/diagrams/` |
| K8s/OpenShift Guide | `k8s-openshift/README.md` |
| Argo CD Guide | `argocd/README.md` |
| Monitoring Guide | `monitoring/README.md` |

## Scripts

| Script | Purpose |
|--------|---------|
| `scripts/integration_test.sh` | Run 18 automated integration tests (CA-01 to CA-06) |
| `scripts/backup.sh` | Backup DB + filestore |
| `scripts/restore.sh` | Restore from backup |
| `scripts/deploy.sh` | Rebuild and restart |
| `scripts/setup-cron.sh` | Install daily backup cron |
| `k8s-openshift/scripts/deploy-crc.sh` | Deploy to CRC |
| `k8s-openshift/scripts/deploy-aro.sh` | Deploy to ARO |
| `k8s-openshift/scripts/provision-aro.sh` | Provision ARO cluster on Azure |
| `argocd/install.sh` | Install Argo CD on OpenShift |

## Acceptance Criteria

| CA | Requirement | Status |
|----|-------------|--------|
| CA-01 | App accessible via reverse proxy | DONE |
| CA-02 | Containerized deployment functional | DONE |
| CA-03 | Data persistence validated | DONE |
| CA-04 | Horizontal scaling operational | READY (HPA + manifests) |
| CA-05 | MFA module functional | DONE |
| CA-06 | Centralized logs accessible | DONE |
