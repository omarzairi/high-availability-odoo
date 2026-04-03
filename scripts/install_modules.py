#!/usr/bin/env python3
"""Install Odoo modules for Transport ERP via XML-RPC."""

import sys
import time
import xmlrpc.client

URL = "http://localhost:8069"
DB = "odoo"
USER = "admin"
PASS = "admin"

MODULES = [
    "mail",
    "contacts",
    "calendar",
    "account",
    "fleet",
    "sale_management",
    "purchase",
    "stock",
    "delivery",
    "sale_stock",
    "stock_delivery",
    "hr",
    "hr_fleet",
    "hr_expense",
    "hr_attendance",
    "maintenance",
    "repair",
    "account_fleet",
]


def connect():
    common = xmlrpc.client.ServerProxy(f"{URL}/xmlrpc/2/common")
    uid = common.authenticate(DB, USER, PASS, {})
    if not uid:
        print("ERROR: Authentication failed")
        sys.exit(1)
    models = xmlrpc.client.ServerProxy(f"{URL}/xmlrpc/2/object")
    print(f"Authenticated as uid={uid}")
    return uid, models


def install_module(uid, models, module_name):
    mod_ids = models.execute_kw(
        DB, uid, PASS, "ir.module.module", "search",
        [[("name", "=", module_name)]]
    )
    if not mod_ids:
        print(f"  WARNING: Module '{module_name}' not found, skipping")
        return False

    state = models.execute_kw(
        DB, uid, PASS, "ir.module.module", "read",
        [mod_ids, ["state"]]
    )[0]["state"]

    if state == "installed":
        print(f"  {module_name}: already installed")
        return True

    print(f"  {module_name}: installing (state={state})...")
    models.execute_kw(
        DB, uid, PASS, "ir.module.module", "button_immediate_install",
        [mod_ids]
    )
    print(f"  {module_name}: done")
    return True


def main():
    uid, models = connect()
    print(f"\nInstalling {len(MODULES)} modules...\n")

    for i, mod in enumerate(MODULES, 1):
        print(f"[{i}/{len(MODULES)}]", end="")
        try:
            install_module(uid, models, mod)
        except Exception as e:
            print(f"  ERROR installing {mod}: {e}")
            print("  Reconnecting and continuing...")
            time.sleep(5)
            uid, models = connect()
            try:
                install_module(uid, models, mod)
            except Exception as e2:
                print(f"  FATAL: {mod} failed again: {e2}")

    print("\n=== Module installation complete ===")

    installed = models.execute_kw(
        DB, uid, PASS, "ir.module.module", "search_count",
        [[("state", "=", "installed")]]
    )
    print(f"Total installed modules: {installed}")


if __name__ == "__main__":
    main()
