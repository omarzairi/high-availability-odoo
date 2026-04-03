# MFA Enforcement Module

Extends Odoo 17's built-in `auth_totp` to enforce TOTP enrollment for all
internal users.

## Features

- Configurable enforcement via Settings > General > Users > MFA
- Users without TOTP configured are blocked at login with a clear message
- Admin can enable/disable enforcement globally

## Installation

The module is automatically copied into the Odoo image at build time via the
Dockerfile. To install manually:

```bash
cp -r mfa-module/ addons/mfa_auth
```

Then in Odoo: Apps > Update Apps List > search "MFA Enforcement" > Install.

## Dependencies

- `auth_totp` (bundled with Odoo 17 CE)
