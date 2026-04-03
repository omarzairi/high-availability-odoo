#!/usr/bin/env python3
"""Seed remaining delivery orders + fuel logs."""

import sys
import random
from datetime import datetime, timedelta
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
print(f"uid={uid}")


def x(model, method, *args, **kw):
    try:
        return models.execute_kw(DB, uid, PASS, model, method, *args, **kw)
    except xmlrpc.client.Fault as e:
        if "cannot marshal None" in str(e):
            return None
        raise


def search(model, domain, limit=0):
    kw = {"limit": limit} if limit else {}
    return x(model, "search", [domain], kw)


route_ids = search("transport.route", [])
route_ids.sort()

vehicle_ids = search("fleet.vehicle", [])
vehicle_ids.sort()

driver_ids = []
emp_ids = search("hr.employee", [("job_id.name", "=", "Driver")])
driver_ids = sorted(emp_ids)

customer_ids = search("res.partner", [("customer_rank", ">", 0)])
customer_ids.sort()

print(f"Routes: {route_ids}")
print(f"Vehicles (first 10): {vehicle_ids[:10]}")
print(f"Drivers: {driver_ids}")
print(f"Customers: {customer_ids}")

# Fix existing delivery order #1 - confirm/depart/deliver it
existing = search("transport.delivery.order", [])
if existing:
    eo = x("transport.delivery.order", "read", [existing, ["state", "driver_id", "vehicle_id"]])
    for o in eo:
        print(f"Existing order id={o['id']} state={o['state']}")
        if o["state"] == "draft":
            if not o["driver_id"]:
                x("transport.delivery.order", "write", [[o["id"]], {"driver_id": driver_ids[0], "vehicle_id": vehicle_ids[0]}])
            x("transport.delivery.order", "action_confirm", [[o["id"]]])
            x("transport.delivery.order", "action_depart", [[o["id"]]])
            x("transport.delivery.order", "action_deliver", [[o["id"]]])
            print(f"  -> delivered")

now = datetime.now()

orders_spec = [
    {"ci": 1, "ri": 0, "di": 1, "vi": 1, "state": "delivered", "cargo": "Textiles - 30 pallets", "wt": 8000, "ago": 4},
    {"ci": 2, "ri": 1, "di": 2, "vi": 3, "state": "delivered", "cargo": "Food products - refrigerated", "wt": 15000, "ago": 3},
    {"ci": 3, "ri": 2, "di": 3, "vi": 5, "state": "in_transit", "cargo": "Construction materials", "wt": 20000, "ago": 0},
    {"ci": 4, "ri": 3, "di": 4, "vi": 7, "state": "in_transit", "cargo": "Chemical products", "wt": 10000, "ago": 0},
    {"ci": 5, "ri": 4, "di": -1, "vi": -1, "state": "confirmed", "cargo": "Olive oil barrels", "wt": 5000, "ago": 0},
    {"ci": 0, "ri": 1, "di": -1, "vi": -1, "state": "confirmed", "cargo": "Auto parts", "wt": 7500, "ago": 0},
    {"ci": 1, "ri": 2, "di": -1, "vi": -1, "state": "draft", "cargo": "Furniture", "wt": 3000, "ago": 0},
    {"ci": 2, "ri": 0, "di": -1, "vi": -1, "state": "draft", "cargo": "Clothing shipment", "wt": 2500, "ago": 0},
    {"ci": 3, "ri": 3, "di": -1, "vi": -1, "state": "draft", "cargo": "Medical supplies", "wt": 1800, "ago": 0},
]

print(f"\n=== Creating {len(orders_spec)} delivery orders ===")
new_del_ids = []
for i, o in enumerate(orders_spec):
    planned = now - timedelta(days=o["ago"]) if o["ago"] else now + timedelta(days=i + 1)
    vals = {
        "partner_id": customer_ids[o["ci"] % len(customer_ids)],
        "route_id": route_ids[o["ri"] % len(route_ids)],
        "cargo_description": o["cargo"],
        "cargo_weight_kg": o["wt"],
        "date_planned": planned.strftime("%Y-%m-%d %H:%M:%S"),
    }
    if o["di"] >= 0 and o["di"] < len(driver_ids):
        vals["driver_id"] = driver_ids[o["di"]]
    if o["vi"] >= 0 and o["vi"] < len(vehicle_ids):
        vals["vehicle_id"] = vehicle_ids[o["vi"]]

    did = x("transport.delivery.order", "create", [vals])
    new_del_ids.append(did)
    print(f"  id={did} cargo={o['cargo']} target_state={o['state']}")

    if o["state"] in ("confirmed", "in_transit", "delivered"):
        x("transport.delivery.order", "action_confirm", [[did]])
    if o["state"] in ("in_transit", "delivered"):
        if o["di"] < 0:
            x("transport.delivery.order", "write", [[did], {
                "driver_id": driver_ids[0],
                "vehicle_id": vehicle_ids[0],
            }])
        x("transport.delivery.order", "action_depart", [[did]])
    if o["state"] == "delivered":
        x("transport.delivery.order", "action_deliver", [[did]])

# Fuel logs for delivered + in_transit orders
print("\n=== Creating Fuel Logs ===")
all_del = search("transport.delivery.order", [("state", "in", ["delivered", "in_transit"])])
stations = ["Shell Tunis Centre", "Total Sfax Nord", "Agil Sousse", "Shell Bizerte Port", "Total Gabes"]
for did in all_del:
    o = x("transport.delivery.order", "read", [[did]], {"fields": ["vehicle_id", "driver_id"]})[0]
    if o["vehicle_id"] and o["driver_id"]:
        liters = round(random.uniform(80, 200), 1)
        fid = x("transport.fuel.log", "create", [{
            "delivery_order_id": did,
            "vehicle_id": o["vehicle_id"][0],
            "driver_id": o["driver_id"][0],
            "date": (now - timedelta(days=random.randint(0, 5))).strftime("%Y-%m-%d"),
            "liters": liters,
            "price_per_liter": 1.52,
            "odometer": random.randint(50000, 200000),
            "station": random.choice(stations),
        }])
        print(f"  Fuel log id={fid} for delivery id={did}: {liters}L")

print("\n=== Done! ===")
total_del = len(search("transport.delivery.order", []))
total_fuel = len(search("transport.fuel.log", []))
print(f"Total delivery orders: {total_del}")
print(f"Total fuel logs: {total_fuel}")
