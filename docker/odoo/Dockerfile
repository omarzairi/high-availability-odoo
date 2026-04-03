FROM odoo:17.0

USER root

RUN apt-get update \
    && apt-get install -y --no-install-recommends curl \
    && rm -rf /var/lib/apt/lists/*

COPY mfa-module /mnt/extra-addons/mfa_auth

RUN chown -R odoo:odoo /mnt/extra-addons/mfa_auth

USER odoo

HEALTHCHECK --interval=30s --timeout=10s --start-period=60s --retries=3 \
    CMD curl -f http://localhost:8069/web/health || exit 1

EXPOSE 8069 8072
