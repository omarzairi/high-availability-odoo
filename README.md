# Odoo ERP - Transport Company

Containerized High-Availability Odoo 17 ERP for a transport company with
MFA enforcement, Nginx reverse proxy with TLS, and automated backups.

## Architecture

```
Internet --> Firewall (firewalld) --> Nginx (HTTPS 443) --> Odoo (8069) --> PostgreSQL (5432)
```

Three deployment environments:
1. **Development** - Rocky Linux VM with Docker Compose (this setup)
2. **Validation** - OpenShift Local (CRC)
3. **Production** - Azure Red Hat OpenShift (ARO)

## Project Structure

```
odoo-erp/
├── docker/              # Dockerfiles
│   └── odoo/Dockerfile
├── k8s-openshift/       # OpenShift/K8s manifests (Phase 3)
├── config/
│   └── odoo.conf        # Odoo server configuration
├── nginx/
│   ├── nginx.conf       # Reverse proxy with TLS
│   └── certs/           # TLS certificates (not in git)
├── addons/              # Deployed custom Odoo modules
├── mfa-module/          # MFA enforcement module source
├── scripts/
│   ├── backup.sh        # Database + filestore backup
│   ├── restore.sh       # Restore from backup
│   ├── deploy.sh        # Rebuild and restart services
│   ├── logs.sh          # Tail all service logs
│   ├── firewall-update.sh  # Harden firewall rules
│   └── setup-cron.sh    # Install backup cron job
├── docs/                # Documentation
├── data/                # Odoo filestore (not in git)
├── logs/                # Application logs (not in git)
├── postgres/            # PostgreSQL data + backups (not in git)
├── backups/             # Filestore backups (not in git)
├── docker-compose.yml
├── .env.example         # Template for secrets
├── .env                 # Actual secrets (not in git)
└── .gitignore
```

## Quick Start

```bash
# 1. Clone and configure
cd /home/deez/odoo-erp
cp .env.example .env
# Edit .env with strong passwords (see .env.example for instructions)
# Update config/odoo.conf db_password and admin_passwd to match

# 2. Build and start
docker compose up -d --build

# 3. Access
# HTTPS: https://<VM-IP>  (self-signed cert warning expected)
# First run: create database via Odoo's web interface

# 4. Update firewall (run once, requires sudo)
sudo bash scripts/firewall-update.sh

# 5. Set up daily backups
bash scripts/setup-cron.sh
```

## Scripts

| Script | Purpose |
|--------|---------|
| `scripts/backup.sh [N]` | Backup DB + filestore, keep last N (default 7) |
| `scripts/restore.sh <dump> [tar]` | Restore from backup |
| `scripts/deploy.sh` | Rebuild images and restart services |
| `scripts/logs.sh [service]` | Tail service logs |
| `scripts/firewall-update.sh` | Remove unnecessary ports from firewall |
| `scripts/setup-cron.sh` | Install daily backup cron job |

## MFA Module

Enforces TOTP (two-factor authentication) for all internal users. Built on
Odoo's `auth_totp`. Enable enforcement in Settings > General > Users > MFA.

See `mfa-module/README.md` for details.

## Security

- TLS termination at Nginx (self-signed for dev, replace for production)
- Hardened Rocky Linux host (SELinux enforcing, firewalld, Fail2ban, AIDE)
- Docker: non-root containers, no-new-privileges, resource limits
- Strong passwords generated with `openssl rand`
- `list_db = False` prevents database listing
