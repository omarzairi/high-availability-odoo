from odoo import fields, models


class ResConfigSettings(models.TransientModel):
    _inherit = "res.config.settings"

    mfa_enforce_all = fields.Boolean(
        string="Enforce MFA for All Internal Users",
        config_parameter="mfa_auth.enforce_all",
        help="When enabled, all internal users must configure TOTP "
             "before they can use the system.",
    )
