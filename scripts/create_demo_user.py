#!/usr/bin/env python3
"""Create a restricted demo user for Farah Jamoussi via XML-RPC.

Grants: Transport (User), Contacts, Fleet read-only.
Denies:  Settings, Admin, Sales Manager, Transport Manager, HR Manager, etc.
MFA is enforced by the mfa_auth module on first login.
"""

import sys
import xmlrpc.client

URL = "http://localhost:8069"
DB = "odoo"
USER = "admin"
PASS = "admin"

DEMO_LOGIN = "farah.jamoussi@enicar.ucar.tn"
DEMO_PASSWORD = "demo"
DEMO_NAME = "Farah Jamoussi"

common = xmlrpc.client.ServerProxy(f"{URL}/xmlrpc/2/common")
uid = common.authenticate(DB, USER, PASS, {})
if not uid:
    print("ERROR: admin authentication failed – check URL/DB/credentials")
    sys.exit(1)
models = xmlrpc.client.ServerProxy(f"{URL}/xmlrpc/2/object", allow_none=True)
print(f"Authenticated as admin (uid={uid})")


def x(model, method, *args, **kw):
    return models.execute_kw(DB, uid, PASS, model, method, *args, **kw)


def search(model, domain, limit=0):
    kw = {"limit": limit} if limit else {}
    return x(model, "search", [domain], kw)


def ref(xmlid):
    """Resolve an XML-ID to a database ID."""
    ids = x("ir.model.data", "search_read",
            [[("module", "=", xmlid.split(".")[0]),
              ("name", "=", xmlid.split(".")[1])]],
            {"fields": ["res_id"], "limit": 1})
    return ids[0]["res_id"] if ids else False


# ── Resolve group IDs ────────────────────────────────────────────────
groups_to_grant = [
    "base.group_user",                              # Internal User (required)
    "transport_management.group_transport_user",     # Transport / User (read delivery orders, fuel logs)
]

groups_to_deny = [
    "base.group_system",           # Settings / Admin
    "base.group_erp_manager",      # Access Rights
    "sales_team.group_sale_manager",
    "transport_management.group_transport_manager",
]

grant_ids = []
for xmlid in groups_to_grant:
    gid = ref(xmlid)
    if gid:
        grant_ids.append(gid)
        print(f"  Grant: {xmlid} (id={gid})")
    else:
        print(f"  WARN: {xmlid} not found – module may not be installed")

deny_ids = []
for xmlid in groups_to_deny:
    gid = ref(xmlid)
    if gid:
        deny_ids.append(gid)

# ── Create or update the user ────────────────────────────────────────
existing = search("res.users", [("login", "=", DEMO_LOGIN)], limit=1)

group_cmds = [(4, gid) for gid in grant_ids]  # add granted groups
group_cmds += [(3, gid) for gid in deny_ids]  # remove denied groups

vals = {
    "name": DEMO_NAME,
    "login": DEMO_LOGIN,
    "email": DEMO_LOGIN,
    "password": DEMO_PASSWORD,
    "groups_id": group_cmds,
}

if existing:
    x("res.users", "write", [existing, vals])
    user_id = existing[0]
    print(f"\nUpdated existing user '{DEMO_LOGIN}' (id={user_id})")
else:
    user_id = x("res.users", "create", [vals])
    print(f"\nCreated user '{DEMO_LOGIN}' (id={user_id})")

# ── Verify final groups ──────────────────────────────────────────────
user_data = x("res.users", "read", [[user_id]], {"fields": ["groups_id", "name", "login"]})[0]
group_names = x("res.groups", "read", [user_data["groups_id"]], {"fields": ["full_name"]})
print(f"\nUser: {user_data['name']} <{user_data['login']}>")
print("Assigned groups:")
for g in sorted(group_names, key=lambda g: g["full_name"]):
    print(f"  - {g['full_name']}")

print(f"""
=== Demo user ready ===
Login:    {DEMO_LOGIN}
Password: {DEMO_PASSWORD}
MFA:      Will be enforced on first login (mfa_auth module)

She can see:  Transport dashboard, delivery orders, fuel logs, contacts
She cannot:   Manage routes, delete records, access Settings, Sales Manager, HR
""")
