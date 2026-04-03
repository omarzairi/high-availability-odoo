import logging

from odoo import _, api, models
from odoo.exceptions import AccessDenied
from odoo.http import request

_logger = logging.getLogger(__name__)


class ResUsers(models.Model):
    _inherit = "res.users"

    @api.model
    def _check_mfa_enforcement(self, user):
        """Block login for internal users who haven't set up TOTP
        when enforcement is enabled."""
        enforce = (
            self.env["ir.config_parameter"]
            .sudo()
            .get_param("mfa_auth.enforce_all", "False")
        )
        if enforce != "True":
            return

        if not user.has_group("base.group_user"):
            return

        if user.totp_enabled:
            return

        # Allow access to the TOTP setup wizard itself
        if request and request.httprequest.path.startswith(
            ("/web/action/load", "/auth_totp", "/web/dataset/call_kw/auth_totp")
        ):
            return

        _logger.warning(
            "MFA enforcement: user %s (id=%d) blocked — TOTP not configured",
            user.login,
            user.id,
        )
        raise AccessDenied(
            _("Multi-factor authentication is required. "
              "Please configure TOTP in your account settings.")
        )

    @classmethod
    def _login(cls, db, login, password, user_agent_env):
        uid = super()._login(db, login, password, user_agent_env)
        if uid:
            with cls.pool.cursor() as cr:
                env = api.Environment(cr, uid, {})
                user = env["res.users"].browse(uid)
                user._check_mfa_enforcement(user)
        return uid
