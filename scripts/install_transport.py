#!/usr/bin/env python3
"""Install the transport_management custom module via XML-RPC."""

import sys
import xmlrpc.client

URL = "http://localhost:8069"
DB = "odoo"
USER = "admin"
PASS = "admin"


def main():
    common = xmlrpc.client.ServerProxy(f"{URL}/xmlrpc/2/common")
    uid = common.authenticate(DB, USER, PASS, {})
    if not uid:
        print("ERROR: Authentication failed")
        sys.exit(1)

    models = xmlrpc.client.ServerProxy(f"{URL}/xmlrpc/2/object")
    print(f"Authenticated as uid={uid}")

    # Update module list first so Odoo sees the new module
    print("Updating module list...")
    models.execute_kw(
        DB, uid, PASS, "ir.module.module", "update_list", []
    )

    mod_ids = models.execute_kw(
        DB, uid, PASS, "ir.module.module", "search",
        [[("name", "=", "transport_management")]]
    )
    if not mod_ids:
        print("ERROR: Module 'transport_management' not found!")
        print("Available custom modules:")
        custom = models.execute_kw(
            DB, uid, PASS, "ir.module.module", "search_read",
            [[("application", "=", True), ("state", "!=", "installed")]],
            {"fields": ["name", "state"], "limit": 20}
        )
        for m in custom:
            print(f"  {m['name']}: {m['state']}")
        sys.exit(1)

    state = models.execute_kw(
        DB, uid, PASS, "ir.module.module", "read",
        [mod_ids, ["state"]]
    )[0]["state"]
    print(f"Module state: {state}")

    if state == "installed":
        print("Already installed. Upgrading...")
        models.execute_kw(
            DB, uid, PASS, "ir.module.module", "button_immediate_upgrade",
            [mod_ids]
        )
    else:
        print("Installing transport_management...")
        models.execute_kw(
            DB, uid, PASS, "ir.module.module", "button_immediate_install",
            [mod_ids]
        )
    print("Done! transport_management is installed.")


if __name__ == "__main__":
    main()
