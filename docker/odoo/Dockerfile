FROM odoo:17.0

USER root

# hadolint ignore=DL3008
RUN apt-get update \
    && apt-get install -y --no-install-recommends curl \
    && rm -rf /var/lib/apt/lists/*

COPY mfa-module /mnt/extra-addons/mfa_auth
COPY transport-module /mnt/extra-addons/transport_management
COPY theme-module /mnt/extra-addons/fly_theme

RUN chown -R odoo:odoo /mnt/extra-addons \
    && chmod -R a+rX /mnt/extra-addons

USER odoo

HEALTHCHECK --interval=30s --timeout=10s --start-period=60s --retries=3 \
    CMD curl -f http://localhost:8069/web/health || exit 1

EXPOSE 8069 8072
