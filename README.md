# Odoo ERP - Transport Company

Containerized High-Availability Odoo ERP for Transport Company with MFA Module.

## Directory Structure

```
odoo-erp/
├── config/          # Odoo configuration files
├── addons/          # Custom Odoo modules (including MFA)
├── data/            # Odoo data directory
├── logs/            # Application logs
├── backups/         # Backup files
├── nginx/           # Nginx configuration (for production)
├── mfa-module/      # MFA module source code
├── postgres/
│   ├── data/        # PostgreSQL data
│   └── backups/     # Database backups
├── docker-compose.yml
├── .env             # Environment variables (secrets)
└── README.md
```

## Quick Start

1. Edit `.env` file with secure passwords
2. Start services:
   ```bash
   cd /home/deez/odoo-erp
   docker compose up -d
   ```
3. Access Odoo at http://localhost:8069

## Security Notes

- Change all default passwords in `.env` and `config/odoo.conf`
- Enable HTTPS with Nginx for production
- Implement MFA module for enhanced security
- Regular backups are essential

## MFA Module

The MFA module should be developed in the `mfa-module/` directory and then
copied to `addons/` for Odoo to recognize it.
