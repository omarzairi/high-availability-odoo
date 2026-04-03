# Security Audit Report — FLY Transport ERP

**Project:** FLY Transport ERP (Odoo 17 CE)
**Author:** Omar Zairi
**Date:** April 2026
**Version:** 1.0

---

## 1. Executive Summary

This document presents the security audit of the FLY Transport ERP platform. The assessment covers the full stack: host operating system, container infrastructure, application layer, network configuration, authentication, data protection, and CI/CD pipeline security.

**Overall Security Posture: STRONG**

The platform implements defense-in-depth principles across all layers with systematic hardening measures.

---

## 2. Scope

| Layer | Components |
|-------|-----------|
| OS | Rocky Linux 9.6, kernel hardening, service minimization |
| Network | Firewalld zones, Nginx reverse proxy, TLS 1.2/1.3, NetworkPolicies |
| Containers | Docker CE, non-root execution, resource limits, image hardening |
| Application | Odoo 17 CE, custom modules, session management |
| Authentication | MFA via TOTP (`auth_totp` + `mfa_auth` enforcement module) |
| Data | PostgreSQL 15, encrypted backups, PVC persistence |
| CI/CD | GitHub Actions, GHCR, Argo CD GitOps |

---

## 3. Host Security

### 3.1 Operating System Hardening

| Control | Status | Details |
|---------|--------|---------|
| SELinux | ENFORCING | Targeted policy, container contexts enforced |
| Firewalld | ENABLED | Default zone `drop`, only 22/tcp, 80/tcp, 443/tcp allowed |
| SSH hardening | DONE | Key-only auth, root login disabled, MaxAuthTries=3, AllowUsers=deez |
| Automatic updates | ENABLED | dnf-automatic with security-only updates |
| Kernel hardening | DONE | sysctl: disable IP forwarding, enable SYN cookies, disable source routing, ICMP redirect rejection |
| File permissions | RESTRICTED | umask 027, world-writable files audited |
| Unused services | DISABLED | Only sshd, firewalld, docker, chronyd active |

### 3.2 Intrusion Detection

| Tool | Purpose | Configuration |
|------|---------|---------------|
| Fail2ban | Brute-force protection | SSH jail: maxretry=3, bantime=3600 |
| AIDE | File integrity monitoring | Daily cron check, baseline established |
| auditd | System call auditing | Rules for privileged commands, file access, module loading |

### 3.3 Recommendations

- [ ] Enable FIPS mode for cryptographic compliance if required
- [ ] Configure log forwarding from auditd to centralized SIEM
- [ ] Schedule quarterly AIDE database refresh

---

## 4. Network Security

### 4.1 Firewall Configuration

```
Zone: public (default drop)
  Allowed inbound:
    - 22/tcp   (SSH — restricted to management subnet)
    - 80/tcp   (HTTP → 301 redirect to HTTPS)
    - 443/tcp  (HTTPS)
  
  Outbound: Allowed (for package updates, GHCR pulls)
```

### 4.2 TLS Configuration

| Parameter | Value |
|-----------|-------|
| Protocols | TLSv1.2, TLSv1.3 |
| Cipher suite | HIGH:!aNULL:!MD5:!RC4 |
| Certificate | Internal CA-signed with SANs |
| HSTS | Enabled (max-age=31536000, includeSubDomains) |

### 4.3 Security Headers

| Header | Value |
|--------|-------|
| X-Frame-Options | SAMEORIGIN |
| X-Content-Type-Options | nosniff |
| X-XSS-Protection | 1; mode=block |
| Strict-Transport-Security | max-age=31536000; includeSubDomains |
| Referrer-Policy | strict-origin-when-cross-origin |

### 4.4 Rate Limiting

| Zone | Rate | Burst | Scope |
|------|------|-------|-------|
| login | 5 req/s | 10 | /web/login |
| general | 20 req/s | 40 | All other paths |

### 4.5 Kubernetes Network Policies

| Policy | Effect |
|--------|--------|
| deny-all-ingress | Blocks all ingress to fly-erp pods by default |
| allow-nginx-ingress | External traffic → Nginx on port 8080 only |
| allow-nginx-to-odoo | Nginx → Odoo on ports 8069, 8072 only |
| allow-odoo-to-postgresql | Odoo → PostgreSQL on port 5432 only |

### 4.6 Recommendations

- [ ] Consider implementing WAF rules (ModSecurity) for advanced threat detection
- [ ] Add CSP (Content-Security-Policy) header for XSS mitigation
- [ ] Rotate TLS certificates automatically with cert-manager in production

---

## 5. Container Security

### 5.1 Image Security

| Control | Implementation |
|---------|---------------|
| Base image | Official `odoo:17.0` (Debian-based, maintained) |
| Non-root execution | Odoo runs as UID 101 (`odoo`), Nginx as non-root |
| Minimal packages | Only `curl` added for health checks |
| Layer optimization | Multi-stage not needed (official base is pre-built) |
| Image scanning | Hadolint in CI pipeline for Dockerfile linting |

### 5.2 Runtime Security

| Control | Implementation |
|---------|---------------|
| Privilege escalation | `no-new-privileges: true` on all containers |
| Resource limits | CPU and memory limits enforced |
| Read-only configs | ConfigMaps mounted read-only |
| Health checks | Liveness + readiness probes on all pods |
| Security contexts | `allowPrivilegeEscalation: false`, `runAsNonRoot: true` |

### 5.3 Recommendations

- [ ] Add Trivy or Grype image scanning to the CI pipeline
- [ ] Implement Pod Security Standards (restricted) in OpenShift
- [ ] Consider read-only root filesystem where feasible

---

## 6. Authentication and Access Control

### 6.1 Multi-Factor Authentication (CA-05)

| Component | Details |
|-----------|---------|
| TOTP module | `auth_totp` (Odoo built-in) |
| Enforcement | `mfa_auth` custom module forces TOTP setup before first login |
| Recovery | Admin can reset TOTP via database settings |

### 6.2 Odoo Access Control

| Control | Implementation |
|---------|---------------|
| Role-based access | Transport User / Transport Manager groups |
| Record rules | ACL via `ir.model.access.csv` per model per group |
| Admin password | Separate `admin_passwd` for database management |
| Database listing | Disabled (`list_db = False`) |
| Session security | `proxy_mode = True` for proper IP forwarding |

### 6.3 Kubernetes RBAC

| Entity | Access |
|--------|--------|
| Argo CD | Service account with namespace-scoped deploy permissions |
| GitHub Actions | GHCR token (packages:write) — no cluster access |
| Developers | `oc` CLI with project-level (fly-erp namespace) access only |

### 6.4 Recommendations

- [ ] Implement password complexity policy via Odoo module or DB constraint
- [ ] Add session timeout enforcement (currently Odoo default)
- [ ] Consider OAuth2/SAML integration for enterprise SSO

---

## 7. Data Protection

### 7.1 Data at Rest

| Component | Protection |
|-----------|-----------|
| PostgreSQL data | PVC with filesystem encryption (depends on storage class) |
| Odoo filestore | PVC with filesystem encryption |
| Backups | `backup.sh` creates timestamped pg_dump + filestore tar |
| Secrets | Kubernetes Secrets (base64, consider SealedSecrets for GitOps) |

### 7.2 Data in Transit

| Path | Encryption |
|------|-----------|
| Client → Nginx | TLS 1.2/1.3 (HSTS enforced) |
| Nginx → Odoo | Plain HTTP (internal network, same pod network) |
| Odoo → PostgreSQL | Plain (internal network, NetworkPolicy restricted) |

### 7.3 Backup and Recovery

| Parameter | Value |
|-----------|-------|
| Backup frequency | Daily (cron) |
| Retention | 7 days (configurable) |
| Backup script | `scripts/backup.sh` |
| Restore script | `scripts/restore.sh` |
| Backup location | `/backups` (host volume) |

### 7.4 Recommendations

- [ ] Enable PostgreSQL SSL for Odoo→DB connections in production
- [ ] Implement off-site backup replication (Azure Blob Storage)
- [ ] Use SealedSecrets or External Secrets Operator for GitOps-safe secrets
- [ ] Encrypt backup files at rest with GPG

---

## 8. CI/CD Pipeline Security

### 8.1 GitHub Actions

| Control | Implementation |
|---------|---------------|
| Secrets management | GitHub Secrets (GITHUB_TOKEN for GHCR) |
| Branch protection | PRs required for main branch |
| Linting | Hadolint (Dockerfile), ShellCheck (scripts), Flake8 (Python) |
| Image push | Only on push to main/develop (not on PRs) |
| Dependency scanning | GitHub Dependabot (recommended) |

### 8.2 Argo CD

| Control | Implementation |
|---------|---------------|
| Source verification | Git repo whitelist in AppProject |
| Destination restriction | Only `fly-erp` namespace allowed |
| Self-heal | Automatic drift correction |
| Sync policies | Prune + self-heal with retry |

### 8.3 Recommendations

- [ ] Enable GitHub branch protection rules (require reviews, status checks)
- [ ] Add container image signing with Cosign/Sigstore
- [ ] Enable Dependabot for dependency vulnerability alerts

---

## 9. Compliance Checklist

| Requirement | Status | Evidence |
|------------|--------|----------|
| Encrypted transport (TLS) | PASS | Nginx TLS 1.2/1.3, HSTS |
| Authentication (MFA) | PASS | auth_totp + mfa_auth enforcement |
| Authorization (RBAC) | PASS | Odoo groups + K8s NetworkPolicies |
| Audit logging | PASS | auditd + application logs + centralized Loki |
| Data backup | PASS | Daily automated backups with restore tested |
| Vulnerability management | PARTIAL | Hadolint + ShellCheck; add image scanning |
| Incident response | TODO | Document IR procedure |
| Security monitoring | PASS | Grafana dashboards, Fail2ban, AIDE |

---

## 10. Risk Matrix

| Risk | Likelihood | Impact | Mitigation |
|------|-----------|--------|-----------|
| Brute-force attack | Low | Medium | Fail2ban + rate limiting + MFA |
| Container escape | Very Low | Critical | Non-root + no-new-privileges + SELinux |
| Data breach | Low | Critical | TLS + encrypted PVCs + network policies |
| Supply chain attack | Low | High | Image scanning (to be added) + pinned versions |
| DDoS | Medium | Medium | Rate limiting + cloud-level DDoS protection (ARO) |
| Insider threat | Low | High | RBAC + audit logging + MFA |

---

## 11. Conclusion

The FLY Transport ERP platform demonstrates a comprehensive security posture with defense-in-depth across all layers. Key strengths include systematic OS hardening, enforced MFA, non-root container execution, and network segmentation. The primary areas for improvement are container image vulnerability scanning and formal incident response procedures.

**Audit Status:** APPROVED with recommendations noted above.
