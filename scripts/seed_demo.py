#!/usr/bin/env python3
"""Seed demo data for Transport ERP via XML-RPC."""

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
    print("ERROR: Authentication failed")
    sys.exit(1)
models = xmlrpc.client.ServerProxy(f"{URL}/xmlrpc/2/object", allow_none=True)
print(f"Authenticated as uid={uid}")


def x(model, method, *args, **kw):
    try:
        return models.execute_kw(DB, uid, PASS, model, method, *args, **kw)
    except xmlrpc.client.Fault as e:
        if "cannot marshal None" in str(e):
            return True
        raise


def create(model, vals):
    return x(model, "create", [vals])


def search(model, domain, limit=0):
    kw = {}
    if limit:
        kw = {"limit": limit}
    return x(model, "search", [domain], kw)


# ── 1. ROUTES ──────────────────────────────────────────────────────────
print("\n=== Creating Routes ===")
routes_data = [
    {"origin_city": "Tunis",   "destination_city": "Sfax",      "distance_km": 270, "estimated_duration": 3.0, "toll_cost": 15.0},
    {"origin_city": "Tunis",   "destination_city": "Sousse",    "distance_km": 140, "estimated_duration": 1.75, "toll_cost": 8.0},
    {"origin_city": "Tunis",   "destination_city": "Bizerte",   "distance_km": 65,  "estimated_duration": 1.0, "toll_cost": 5.0},
    {"origin_city": "Sfax",    "destination_city": "Gabes",     "distance_km": 135, "estimated_duration": 1.5, "toll_cost": 7.0},
    {"origin_city": "Sousse",  "destination_city": "Kairouan",  "distance_km": 60,  "estimated_duration": 0.75, "toll_cost": 4.0},
]
route_ids = []
for r in routes_data:
    rid = create("transport.route", r)
    route_ids.append(rid)
    print(f"  Route: {r['origin_city']} → {r['destination_city']} (id={rid})")

# ── 2. VEHICLE BRANDS/MODELS ──────────────────────────────────────────
print("\n=== Creating Vehicles ===")

brand_ids = search("fleet.vehicle.model.brand", [("name", "=", "Mercedes-Benz")])
if not brand_ids:
    brand_mb = create("fleet.vehicle.model.brand", {"name": "Mercedes-Benz"})
else:
    brand_mb = brand_ids[0]

brand_ids = search("fleet.vehicle.model.brand", [("name", "=", "Renault")])
if not brand_ids:
    brand_re = create("fleet.vehicle.model.brand", {"name": "Renault"})
else:
    brand_re = brand_ids[0]

brand_ids = search("fleet.vehicle.model.brand", [("name", "=", "Iveco")])
if not brand_ids:
    brand_iv = create("fleet.vehicle.model.brand", {"name": "Iveco"})
else:
    brand_iv = brand_ids[0]

model_ids_cache = {}

def get_or_create_model(brand_id, name):
    key = (brand_id, name)
    if key in model_ids_cache:
        return model_ids_cache[key]
    ids = search("fleet.vehicle.model", [("brand_id", "=", brand_id), ("name", "=", name)])
    if ids:
        model_ids_cache[key] = ids[0]
        return ids[0]
    mid = create("fleet.vehicle.model", {"brand_id": brand_id, "name": name})
    model_ids_cache[key] = mid
    return mid

vehicles_data = [
    {"model_brand": brand_mb, "model_name": "Actros 1845",   "plate": "TUN-1234-A", "color": "#003366"},
    {"model_brand": brand_mb, "model_name": "Actros 1845",   "plate": "TUN-1235-A", "color": "#003366"},
    {"model_brand": brand_mb, "model_name": "Atego 1530",    "plate": "TUN-2001-B", "color": "#FFFFFF"},
    {"model_brand": brand_re, "model_name": "T480",          "plate": "TUN-3010-C", "color": "#FF6600"},
    {"model_brand": brand_re, "model_name": "T480",          "plate": "TUN-3011-C", "color": "#FF6600"},
    {"model_brand": brand_re, "model_name": "Master Van",    "plate": "TUN-4050-D", "color": "#CCCCCC"},
    {"model_brand": brand_re, "model_name": "Master Van",    "plate": "TUN-4051-D", "color": "#CCCCCC"},
    {"model_brand": brand_iv, "model_name": "Stralis 480",   "plate": "TUN-5100-E", "color": "#000099"},
    {"model_brand": brand_iv, "model_name": "Stralis 480",   "plate": "TUN-5101-E", "color": "#000099"},
    {"model_brand": brand_iv, "model_name": "Daily 35S",     "plate": "TUN-6200-F", "color": "#336633"},
]
vehicle_ids = []
for v in vehicles_data:
    model_id = get_or_create_model(v["model_brand"], v["model_name"])
    vid = create("fleet.vehicle", {
        "model_id": model_id,
        "license_plate": v["plate"],
        "color": v["color"],
    })
    vehicle_ids.append(vid)
    print(f"  Vehicle: {v['plate']} - {v['model_name']} (id={vid})")

# ── 3. EMPLOYEES ──────────────────────────────────────────────────────
print("\n=== Creating Employees ===")

dept_ids = search("hr.department", [("name", "=", "Transport")])
if not dept_ids:
    dept_transport = create("hr.department", {"name": "Transport"})
else:
    dept_transport = dept_ids[0]

job_driver_ids = search("hr.job", [("name", "=", "Driver")])
if not job_driver_ids:
    job_driver = create("hr.job", {"name": "Driver"})
else:
    job_driver = job_driver_ids[0]

job_dispatch_ids = search("hr.job", [("name", "=", "Dispatcher")])
if not job_dispatch_ids:
    job_dispatch = create("hr.job", {"name": "Dispatcher"})
else:
    job_dispatch = job_dispatch_ids[0]

job_mech_ids = search("hr.job", [("name", "=", "Mechanic")])
if not job_mech_ids:
    job_mech = create("hr.job", {"name": "Mechanic"})
else:
    job_mech = job_mech_ids[0]

employees_data = [
    {"name": "Mohamed Ben Ali",   "job": job_driver,   "work_phone": "+216 71 123 001"},
    {"name": "Ahmed Trabelsi",    "job": job_driver,   "work_phone": "+216 71 123 002"},
    {"name": "Sami Gharbi",       "job": job_driver,   "work_phone": "+216 71 123 003"},
    {"name": "Khaled Mansouri",   "job": job_driver,   "work_phone": "+216 71 123 004"},
    {"name": "Youssef Chebbi",    "job": job_driver,   "work_phone": "+216 71 123 005"},
    {"name": "Fatma Hamdi",       "job": job_dispatch, "work_phone": "+216 71 123 010"},
    {"name": "Nabil Jebali",      "job": job_mech,     "work_phone": "+216 71 123 020"},
    {"name": "Omar Zairi",        "job": False,        "work_phone": "+216 71 123 100"},
]
employee_ids = []
driver_ids = []
for e in employees_data:
    vals = {
        "name": e["name"],
        "department_id": dept_transport,
        "work_phone": e["work_phone"],
    }
    if e["job"]:
        vals["job_id"] = e["job"]
    eid = create("hr.employee", vals)
    employee_ids.append(eid)
    if e["job"] == job_driver:
        driver_ids.append(eid)
    print(f"  Employee: {e['name']} (id={eid})")

# ── 4. CUSTOMERS ──────────────────────────────────────────────────────
print("\n=== Creating Customers ===")
customers_data = [
    {"name": "Societe Tunisienne de Distribution", "phone": "+216 71 200 001", "city": "Tunis", "country_code": "TN"},
    {"name": "Magasin Central Sfax",               "phone": "+216 74 200 002", "city": "Sfax", "country_code": "TN"},
    {"name": "Sousse Express Logistics",            "phone": "+216 73 200 003", "city": "Sousse", "country_code": "TN"},
    {"name": "Bizerte Port Services",               "phone": "+216 72 200 004", "city": "Bizerte", "country_code": "TN"},
    {"name": "Gabes Industrial Group",              "phone": "+216 75 200 005", "city": "Gabes", "country_code": "TN"},
    {"name": "Kairouan Olive Oil Export",            "phone": "+216 77 200 006", "city": "Kairouan", "country_code": "TN"},
]

tn_ids = search("res.country", [("code", "=", "TN")])
tn_country = tn_ids[0] if tn_ids else False

customer_ids = []
for c in customers_data:
    vals = {
        "name": c["name"],
        "phone": c["phone"],
        "city": c["city"],
        "customer_rank": 1,
        "is_company": True,
    }
    if tn_country:
        vals["country_id"] = tn_country
    cid = create("res.partner", vals)
    customer_ids.append(cid)
    print(f"  Customer: {c['name']} (id={cid})")

# ── 5. DELIVERY ORDERS ───────────────────────────────────────────────
print("\n=== Creating Delivery Orders ===")

now = datetime.now()
orders_data = [
    {"partner_idx": 0, "route_idx": 0, "driver_idx": 0, "vehicle_idx": 0, "state": "delivered", "cargo": "Electronics - 50 pallets", "weight": 12000, "days_ago": 5},
    {"partner_idx": 1, "route_idx": 0, "driver_idx": 1, "vehicle_idx": 1, "state": "delivered", "cargo": "Textiles - 30 pallets", "weight": 8000, "days_ago": 4},
    {"partner_idx": 2, "route_idx": 1, "driver_idx": 2, "vehicle_idx": 3, "state": "delivered", "cargo": "Food products - refrigerated", "weight": 15000, "days_ago": 3},
    {"partner_idx": 3, "route_idx": 2, "driver_idx": 3, "vehicle_idx": 5, "state": "in_transit", "cargo": "Construction materials", "weight": 20000, "days_ago": 0},
    {"partner_idx": 4, "route_idx": 3, "driver_idx": 4, "vehicle_idx": 7, "state": "in_transit", "cargo": "Chemical products", "weight": 10000, "days_ago": 0},
    {"partner_idx": 5, "route_idx": 4, "driver_idx": None, "vehicle_idx": None, "state": "confirmed", "cargo": "Olive oil barrels", "weight": 5000, "days_ago": 0},
    {"partner_idx": 0, "route_idx": 1, "driver_idx": None, "vehicle_idx": None, "state": "confirmed", "cargo": "Auto parts", "weight": 7500, "days_ago": 0},
    {"partner_idx": 1, "route_idx": 2, "driver_idx": None, "vehicle_idx": None, "state": "draft", "cargo": "Furniture", "weight": 3000, "days_ago": 0},
    {"partner_idx": 2, "route_idx": 0, "driver_idx": None, "vehicle_idx": None, "state": "draft", "cargo": "Clothing shipment", "weight": 2500, "days_ago": 0},
    {"partner_idx": 3, "route_idx": 3, "driver_idx": None, "vehicle_idx": None, "state": "draft", "cargo": "Medical supplies", "weight": 1800, "days_ago": 0},
]

delivery_ids = []
for i, o in enumerate(orders_data):
    planned = now - timedelta(days=o["days_ago"]) if o["days_ago"] else now + timedelta(days=i)
    vals = {
        "partner_id": customer_ids[o["partner_idx"]],
        "route_id": route_ids[o["route_idx"]],
        "cargo_description": o["cargo"],
        "cargo_weight_kg": o["weight"],
        "date_planned": planned.strftime("%Y-%m-%d %H:%M:%S"),
    }
    if o["driver_idx"] is not None:
        vals["driver_id"] = driver_ids[o["driver_idx"]]
    if o["vehicle_idx"] is not None:
        vals["vehicle_id"] = vehicle_ids[o["vehicle_idx"]]

    did = create("transport.delivery.order", vals)
    delivery_ids.append(did)
    print(f"  Delivery: DEL (id={did}) state={o['state']} cargo={o['cargo']}")

    # Transition states
    if o["state"] in ("confirmed", "in_transit", "delivered"):
        x("transport.delivery.order", "action_confirm", [[did]])
    if o["state"] in ("in_transit", "delivered"):
        x("transport.delivery.order", "action_depart", [[did]])
    if o["state"] == "delivered":
        x("transport.delivery.order", "action_deliver", [[did]])

# ── 6. FUEL LOGS ─────────────────────────────────────────────────────
print("\n=== Creating Fuel Logs ===")

stations = ["Shell Tunis Centre", "Total Sfax Nord", "Agil Sousse", "Shell Bizerte Port", "Total Gabes"]
for i, did in enumerate(delivery_ids[:5]):
    order = x("transport.delivery.order", "read", [[did]], {"fields": ["vehicle_id", "driver_id"]})[0]
    if order["vehicle_id"] and order["driver_id"]:
        liters = random.uniform(80, 200)
        fid = create("transport.fuel.log", {
            "delivery_order_id": did,
            "vehicle_id": order["vehicle_id"][0],
            "driver_id": order["driver_id"][0],
            "date": (now - timedelta(days=5 - i)).strftime("%Y-%m-%d"),
            "liters": round(liters, 1),
            "price_per_liter": 1.52,
            "odometer": random.randint(50000, 200000),
            "station": random.choice(stations),
        })
        print(f"  Fuel Log: {round(liters, 1)}L for delivery id={did} (log id={fid})")

print("\n=== Demo data seeding complete! ===")
print(f"  Routes: {len(route_ids)}")
print(f"  Vehicles: {len(vehicle_ids)}")
print(f"  Employees: {len(employee_ids)} ({len(driver_ids)} drivers)")
print(f"  Customers: {len(customer_ids)}")
print(f"  Delivery Orders: {len(delivery_ids)}")
