# Monitoring — FLY Transport ERP

Centralized logging and observability stack fulfilling **CA-06** (centralized logs accessible).

## Architecture

```
┌──────────┐     ┌──────────┐     ┌─────────┐
│ Promtail │────▶│   Loki   │◀────│ Grafana │
│ (agent)  │     │ (store)  │     │  (UI)   │
└──────────┘     └──────────┘     └─────────┘
     │                                 │
     ▼                                 ▼
  Container                      Dashboards:
  logs from:                     - Odoo logs
  - Odoo                         - Error rate
  - Nginx                        - PostgreSQL
  - PostgreSQL                   - Nginx access
```

## Docker Compose (Development)

```bash
cd monitoring/docker
docker compose -f docker-compose.monitoring.yaml up -d
```

Access Grafana at `http://localhost:3000` (admin / FlyAdmin2024).

## OpenShift (Validation / Production)

```bash
oc apply -k monitoring/k8s/
```

Create a Route to expose Grafana:

```bash
oc expose svc/grafana -n fly-erp
```

## Included Components

| Component  | Purpose                     | Port |
|------------|-----------------------------|------|
| Loki       | Log aggregation and storage | 3100 |
| Promtail   | Log collection agent        | 9080 |
| Prometheus | Metrics collection          | 9090 |
| Grafana    | Visualization dashboards    | 3000 |

## Pre-built Dashboard

The `FLY ERP — Overview` dashboard includes:

- Odoo application logs (filterable by level)
- Nginx access logs
- Odoo error rate over time
- PostgreSQL query logs
