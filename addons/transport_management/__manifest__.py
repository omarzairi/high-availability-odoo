{
    "name": "Transport Management",
    "version": "17.0.1.0.0",
    "category": "Transport",
    "summary": "Route planning, delivery orders, driver assignment for transport companies",
    "description": """
        Custom transport management module for freight and delivery operations.
        Features: routes, delivery orders with state workflow, fuel log tracking,
        driver/vehicle assignment, and transport dashboard.
    """,
    "author": "TransTunisia",
    "license": "LGPL-3",
    "depends": ["base", "mail", "fleet", "hr", "sale_management", "contacts"],
    "data": [
        "security/transport_security.xml",
        "security/ir.model.access.csv",
        "data/sequence_data.xml",
        "views/transport_route_views.xml",
        "views/transport_delivery_order_views.xml",
        "views/transport_fuel_log_views.xml",
        "views/transport_menus.xml",
    ],
    "installable": True,
    "application": True,
    "auto_install": False,
}
