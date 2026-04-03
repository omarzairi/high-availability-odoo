# Odoo ERP – Transport Company (Starter)

Simple containerised Odoo for a transport company. Database runs in Docker. Use this as a starting point for files, DB, and first run.

---

## 1. Connect Docker to your account

```bash
docker login
# Enter your Docker Hub username and password (or Access Token)
```

See [DOCKER_LOGIN.md](./DOCKER_LOGIN.md) for details.

---

## 2. Project layout (files and DB)

```
odoo-erp/
├── .env                    # Secrets: POSTGRES_PASSWORD (change it)
├── docker-compose.yml      # Defines: db (PostgreSQL) + odoo (app)
├── config/
│   └── odoo.conf          # Odoo config (db_host=db, ports, addons path)
├── addons/                 # Custom modules (e.g. MFA) – empty at start
├── mfa-module/             # Your MFA module source (to copy into addons/)
├── data/                   # Odoo filestore (attachments, etc.)
├── logs/                   # Odoo logs
├── postgres/
│   ├── data/              # ← PostgreSQL database files (DB lives here)
│   └── backups/           # DB backup target
└── README.md, PROJECT_GUIDE.md, DOCKER_LOGIN.md
```

- **DB:** PostgreSQL runs in the `db` container. Data is stored on the host in `postgres/data/`. Same data is reused every time you `docker compose up`.
- **Odoo:** Uses that DB via `config/odoo.conf` and env vars. Code/config: `config/`, `addons/`. Filestore: `data/`.

---

## 3. First run

```bash
cd /home/deez/odoo-erp

# Optional: set a real password
# echo "POSTGRES_PASSWORD=YourStrongPassword" > .env

docker compose up -d
```

- First start pulls images and creates the DB; it can take a few minutes.
- Open: **http://localhost:8069** (or http://&lt;VM-IP&gt;:8069 from another machine).

---

## 4. First time in Odoo (create database)

1. **Create database**
   - Master password: use the same as in `config/odoo.conf` → `admin_passwd` (or set it in Odoo’s first screen).
   - Database name: e.g. `transport_company`
   - Email, password, language: set and remember them.

2. **Choose apps for transport**
   - In Apps, install for example:
     - **Fleet** (vehicles, drivers)
     - **Inventory** (stock, warehouses)
     - **Sales** / **Purchase** (orders, suppliers)
     - **Invoicing** (invoices)
   - Start with Fleet + Sales + Invoicing for a minimal transport ERP.

3. **Where the DB is**
   - The actual PostgreSQL data is in `postgres/data/` on the host.
   - To backup: copy that folder or use `pg_dump` from inside the `db` container (e.g. into `postgres/backups/`).

---

## 5. Useful commands

```bash
cd /home/deez/odoo-erp

# Start
docker compose up -d

# Logs
docker compose logs -f odoo
docker compose logs -f db

# Stop
docker compose down

# DB backup (from host)
docker compose exec db pg_dump -U odoo odoo > postgres/backups/odoo_$(date +%Y%m%d).sql
```

---

## 6. MFA module (later)

- Your starter module is in `mfa-module/`. To use it in Odoo:
  ```bash
  cp -r /home/deez/odoo-erp/mfa-module /home/deez/odoo-erp/addons/mfa_auth
  ```
- In Odoo: Apps → Update Apps List → search "MFA" → Install.
- Master password (create database screen): use `admin_master_password_change_me` from `config/odoo.conf` (change it there for production).

This gives you a clear starting point: Docker linked to your account, a simple ERP with Odoo + DB in Docker, and where the files and DB live.
