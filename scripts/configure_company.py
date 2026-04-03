#!/usr/bin/env python3
"""Configure company profile for TransTunisia transport ERP."""

import sys
import xmlrpc.client

URL = "http://localhost:8069"
DB = "odoo"
USER = "admin"
PASS = "admin"

common = xmlrpc.client.ServerProxy(f"{URL}/xmlrpc/2/common")
uid = common.authenticate(DB, USER, PASS, {})
if not uid:
    print("ERROR: Auth failed")
    sys.exit(1)
models = xmlrpc.client.ServerProxy(f"{URL}/xmlrpc/2/object")
print(f"Authenticated uid={uid}")


def x(model, method, *args, **kw):
    try:
        return models.execute_kw(DB, uid, PASS, model, method, *args, **kw)
    except xmlrpc.client.Fault as e:
        if "cannot marshal None" in str(e):
            return None
        raise


# Find Tunisia country
tn_ids = x("res.country", "search", [[("code", "=", "TN")]])
tn_id = tn_ids[0] if tn_ids else False
print(f"Tunisia country id: {tn_id}")

# Find TND currency
tnd_ids = x("res.currency", "search", [[("name", "=", "TND")]])
if not tnd_ids:
    tnd_ids = x("res.currency", "search", [[("name", "=", "TND"), ("active", "=", False)]])
    if tnd_ids:
        x("res.currency", "write", [tnd_ids, {"active": True}])
        print("Activated TND currency")
tnd_id = tnd_ids[0] if tnd_ids else False
print(f"TND currency id: {tnd_id}")

# Update company
company_ids = x("res.company", "search", [[("id", "=", 1)]])
if company_ids:
    vals = {
        "name": "TransTunisia SARL",
        "street": "Zone Industrielle, Rue de l'Industrie",
        "city": "Tunis",
        "zip": "1000",
        "phone": "+216 71 000 100",
        "email": "contact@transtunisia.tn",
        "website": "https://www.transtunisia.tn",
    }
    if tn_id:
        vals["country_id"] = tn_id
    # Currency change skipped if journal items exist
    if tnd_id:
        try:
            x("res.company", "write", [company_ids, {"currency_id": tnd_id}])
            print("Currency set to TND")
        except xmlrpc.client.Fault:
            print("Currency change skipped (journal items exist)")

    x("res.company", "write", [company_ids, vals])
    print(f"Company updated: TransTunisia SARL")

    # Also update the admin partner record
    partner_ids = x("res.company", "read", [company_ids, ["partner_id"]])
    if partner_ids:
        pid = partner_ids[0]["partner_id"][0]
        x("res.partner", "write", [[pid], vals])
        print(f"Partner record updated (id={pid})")
else:
    print("No company found!")

print("\n=== Company configuration complete ===")
