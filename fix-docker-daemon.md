# Fix: "cannot apply additional memory protection after relocation: Permission denied"

The hardening script enabled **Docker user namespace remapping** (`userns-remap`). That can block memory protection inside containers and breaks PostgreSQL/Odoo.

## Fix: use a Docker daemon config without user remapping

Run these commands **as root** (or with sudo):

### 1. Back up current config

```bash
sudo cp /etc/docker/daemon.json /etc/docker/daemon.json.bak
```

### 2. Apply the fixed config

```bash
sudo tee /etc/docker/daemon.json << 'EOF'
{
    "log-driver": "json-file",
    "log-opts": {
        "max-size": "100m",
        "max-file": "5"
    },
    "storage-driver": "overlay2",
    "live-restore": true,
    "userland-proxy": false,
    "default-ulimits": {
        "nofile": { "Name": "nofile", "Hard": 65536, "Soft": 65536 },
        "nproc": { "Name": "nproc", "Hard": 4096, "Soft": 4096 }
    },
    "selinux-enabled": true
}
EOF
```

This removes:
- `userns-remap` (avoids the memory protection error)
- `seccomp-profile` (uses Docker’s default seccomp so containers can run)
- `no-new-privileges` and `icc` (left to compose/containers if needed)

### 3. Restart Docker

```bash
sudo systemctl restart docker
```

### 4. Start Odoo again

```bash
cd /home/deez/odoo-erp
docker compose up -d
docker compose logs -f db
```

If the DB starts cleanly, open http://localhost:8069 and create your database.

---

If you prefer to only disable user remapping and keep the rest of your current `daemon.json`, edit it and remove the line:

```text
"userns-remap": "default",
```

Then run `sudo systemctl restart docker` and `docker compose up -d` again.
