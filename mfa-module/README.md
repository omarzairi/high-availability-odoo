# MFA Module (starter)

Placeholder for the MFA (Multi-Factor Authentication) module.

- Copy this folder into `addons/` as `addons/mfa_auth` (or add `mfa-module` to addons and rename).
- In Odoo: Apps → Update Apps List → search "MFA" → Install.

To implement MFA you will typically add:
- `models/` – e.g. user fields for MFA secret, backup codes
- `controllers/` – e.g. login flow, TOTP verify
- `views/` – e.g. setup wizard, verify screen
- Dependency: `pyotp` or similar in a custom `requirements.txt` for the container
