# Migrate FLY ERP between Red Hat Developer Sandbox clusters

Use this when your sandbox expires and you get a **new API URL** and **new developer namespace** (for example `omarzairi-dev` → `omarzairi1-dev`).

**Nothing** needs to move on **GitHub** or **GHCR**: images stay at `ghcr.io/omarzairi/fly-erp-odoo`. You only migrate **cluster state**: PostgreSQL + Odoo filestore + OpenShift secrets/Grafana settings + Argo CD wiring.

> **Security:** Never paste API tokens into tickets or commits. If a token was exposed, click **Request another token** in the OpenShift console and discard the old one.

---

## 1. What you are moving

| Asset | Where it lives today | Action |
|--------|----------------------|--------|
| PostgreSQL (`odoo` DB) | Patroni pod `postgresql-0` | `pg_dump` → restore on new cluster |
| Filestore (attachments, sessions, themes on disk) | PVC `odoo-filestore` → `/var/lib/odoo` | `oc rsync` / `oc cp` |
| Passwords / Patroni secrets | `Secret/fly-erp-secrets` | Re-apply same `secret.yaml` **or** export YAML (same values = seamless login) |
| Config (Odoo, Nginx, Patroni) | Git + ConfigMaps | Already in repo; Argo or `oc apply -k` recreates them |
| Container image | GHCR | No migration; new cluster pulls same tag |
| Monitoring (Loki, Grafana, Promtail) | Namespace manifests | Re-apply `monitoring/k8s-sandbox` to **new** namespace |
| Argo CD (on your VM / k3d) | `Secret` in `argocd` namespace | New **cluster** URL + **token** + **namespace** in cluster registration |

---

## 2. Before you start (old cluster still running)

Log in to the **old** cluster and export everything to your Rocky VM (or laptop).

### 2.1 Database (custom format, recommended)

```bash
export OLD_NS=omarzairi-dev   # your old project name
oc login --token=<OLD_TOKEN> --server=<OLD_API_SERVER>
mkdir -p ~/sandbox-migrate-$(date +%Y%m%d) && cd ~/sandbox-migrate-$(date +%Y%m%d)

oc exec -n "$OLD_NS" postgresql-0 -c postgresql -- \
  pg_dump -U odoo -Fc -d odoo -f /tmp/odoo.dump
oc cp "$OLD_NS/postgresql-0:/tmp/odoo.dump" ./odoo.dump
```

### 2.2 Filestore (entire `/var/lib/odoo` — includes filestore + sessions)

```bash
ODOO_POD=$(oc get pod -n "$OLD_NS" -l app.kubernetes.io/name=odoo,app.kubernetes.io/component=web -o jsonpath='{.items[0].metadata.name}')
mkdir -p ./odoo-filestore
oc rsync -n "$OLD_NS" "$ODOO_POD:/var/lib/odoo/" ./odoo-filestore/
```

### 2.3 Optional: export Secret as backup (redact before sharing)

```bash
oc get secret fly-erp-secrets -n "$OLD_NS" -o yaml > fly-erp-secrets.backup.yaml
# Remove resourceVersion/uid/namespace if you re-import manually
```

Keep `~/sandbox-migrate-*` until the new cluster is verified.

---

## 3. Point Git & manifests at the new namespace

This repo uses **`k8s-openshift/overlays/sandbox`** with `namespace: omarzairi1-dev` (update `kustomization.yaml` if your new project name differs).

Commit/push so **Argo CD** (if you use it) syncs the right namespace.

---

## 4. New cluster: deploy empty stack, then restore data

### 4.1 Login and project

```bash
oc login --token=<NEW_TOKEN> --server=<NEW_API_SERVER>
oc new-project omarzairi1-dev   # or use the name Console gave you
```

### 4.2 GHCR pull secret (same as before)

```bash
export GHCR_TOKEN=<GitHub PAT with read:packages>
./k8s-openshift/scripts/deploy-sandbox.sh
```

Set `NAMESPACE` inside the script or override — the script should match `omarzairi1-dev`.

### 4.3 Wait for PostgreSQL (Patroni) to be Ready

```bash
oc wait pod/postgresql-0 -n omarzairi1-dev --for=condition=Ready --timeout=600s
```

Ensure `odoo` role + database exist (your `post_init` / first deploy usually creates them). If restore fails with “role does not exist”, create them like your Patroni bootstrap docs.

### 4.4 Stop Odoo before DB restore (avoid open connections)

```bash
oc scale deployment/odoo-web --replicas=0 -n omarzairi1-dev
```

### 4.5 Restore database

```bash
oc cp ./odoo.dump omarzairi1-dev/postgresql-0:/tmp/odoo.dump
oc exec -n omarzairi1-dev postgresql-0 -c postgresql -- \
  bash -c 'dropdb -U odoo odoo 2>/dev/null || true; createdb -U odoo odoo'
oc exec -n omarzairi1-dev postgresql-0 -c postgresql -- \
  pg_restore -U odoo -d odoo --no-owner --role=odoo /tmp/odoo.dump
```

If `pg_restore` prints harmless errors on existing extensions, you can add `--exit-on-error` only after testing.

### 4.6 Restore filestore

Start Odoo once with **one** replica, push files in, restart if needed:

```bash
oc scale deployment/odoo-web --replicas=1 -n omarzairi1-dev
sleep 30
NEW_POD=$(oc get pod -n omarzairi1-dev -l app.kubernetes.io/name=odoo,app.kubernetes.io/component=web -o jsonpath='{.items[0].metadata.name}')
oc rsync -n omarzairi1-dev ./odoo-filestore/ "$NEW_POD:/var/lib/odoo/"
```

Fix ownership if Odoo runs non-root (may need `oc exec` `chown` to the odoo UID used in the image).

### 4.7 Route URL

Your hostname **will change** (new cluster). Update bookmarks and any OAuth redirect URLs if you added external IdPs.

```bash
oc get route fly-erp -n omarzairi1-dev -o jsonpath='https://{.spec.host}{"\n"}'
```

---

## 5. Monitoring stack

Apply monitoring overlay to the **new** namespace:

```bash
oc apply -k monitoring/k8s-sandbox -n omarzairi1-dev
```

Promtail’s `NAMESPACE` in code must match (already updated in repo when you switch namespace).

---

## 6. Argo CD on k3d (remote OpenShift)

1. Register **new** API server in Argo CD (or update existing cluster secret):

   - **Server:** `https://api.rm3.7wse.p1.openshiftapps.com:6443` (your new host)
   - **Bearer token:** from `oc whoami -t` after `oc login` to **new** cluster
   - **Namespaces:** `omarzairi1-dev`

2. Edit Application **fly-erp-sandbox** → destination namespace **omarzairi1-dev** and destination cluster → **new server**.

3. Remove or disable the old cluster entry if it points at the expired sandbox.

See also **`scripts/update-argocd-openshift-cluster.sh`** (updates cluster Secret + restarts controller) and **`scripts/export-sandbox-data.sh`** (DB + filestore export).

---

## 7. GitHub Container Registry

No migration. Confirm pull secret in the new namespace and that the PAT still has **`read:packages`**.

---

## 8. Verification checklist

- [ ] `oc get pods -n omarzairi1-dev` — all Running (Patroni x2, Odoo x1, Nginx, …)
- [ ] HTTPS route opens Odoo login
- [ ] Login with existing admin / DB users
- [ ] Open a record with **attachments** — proves filestore
- [ ] Install modules list matches old (`Apps` → search)
- [ ] Grafana route (if used) loads
- [ ] Argo CD: **Synced / Healthy** on `fly-erp-sandbox`

---

## 9. Rollback

Keep the **old** sandbox exports until the new environment passes tests. Old cluster may disappear on expiry — backups are mandatory.
