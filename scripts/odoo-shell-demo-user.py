# Run via oc (pod supplies PASSWORD; pass -w to odoo):
#
#   cat scripts/odoo-shell-demo-user.py | oc -n omarzairi1-dev exec -i deploy/odoo-web -c odoo -- \
#     sh -c 'odoo shell -d odoo -c /etc/odoo/odoo.conf --no-http -w "$PASSWORD"'
#
# Or: ./scripts/oc-bootstrap-demo-user.sh
# MFA: after login, Preferences -> Two-factor authentication (auth_totp).
login = "farah.jamoussi@enicar.ucar.tn"
password = "demo"
name = "Farah Jamoussi"

User = env["res.users"].sudo()
xmls = [
    "base.group_user",
    "sales_team.group_sale_salesman",
    "stock.group_stock_user",
]
optional = [
    "fleet.fleet_group_user",
    "purchase.group_purchase_user",
]
gids = []
for x in xmls + optional:
    g = env.ref(x, raise_if_not_found=False)
    if g:
        gids.append(g.id)
    elif x in xmls:
        print("WARN: required group missing", x)

existing = User.search([("login", "=", login)], limit=1)
vals = {
    "name": name,
    "email": login,
    "groups_id": [(6, 0, gids)],
    "password": password,
}
if existing:
    existing.write(
        {k: v for k, v in vals.items() if k != "password"}
    )
    existing.write({"password": password})
    print("UPDATED user id=%s login=%s" % (existing.id, login))
    uid = existing.id
else:
    vals["login"] = login
    u = User.create(vals)
    print("CREATED user id=%s login=%s" % (u.id, login))
    uid = u.id

# Optional: require MFA after first TOTP setup — do not set global enforce here
# (would block users without TOTP). Farah: Preferences → two-factor.
env.cr.commit()
print("OK: committed. Login=%s password=%s" % (login, password))
