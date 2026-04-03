{
    "name": "MFA Enforcement",
    "version": "17.0.1.0.0",
    "category": "Extra Tools",
    "summary": "Enforce Multi-Factor Authentication (TOTP) for users",
    "description": """
        Extends Odoo's built-in auth_totp to enforce MFA enrollment.
        Users without TOTP configured are redirected to set it up on login.
        Configurable: enforce for all users or specific groups.
    """,
    "author": "Transport ERP",
    "license": "LGPL-3",
    "depends": ["base", "web", "auth_totp"],
    "data": [
        "security/ir.model.access.csv",
        "views/res_config_settings_views.xml",
    ],
    "installable": True,
    "application": False,
    "auto_install": False,
}
