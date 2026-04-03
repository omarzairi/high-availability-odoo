# Network Flow Diagram

## Request Flow

```mermaid
sequenceDiagram
    participant Client as Browser
    participant FW as Firewalld
    participant Nginx as Nginx (:443)
    participant Odoo as Odoo (:8069)
    participant WS as Odoo Gevent (:8072)
    participant DB as PostgreSQL (:5432)

    Client->>FW: HTTPS Request (:443)
    FW->>Nginx: Forward (allowed)
    
    alt Static Asset
        Nginx->>Odoo: GET /web/static/...
        Odoo-->>Nginx: Cached response
        Nginx-->>Client: 200 + Cache-Control
    else Web Page
        Nginx->>Odoo: proxy_pass :8069
        Odoo->>DB: SQL query
        DB-->>Odoo: Result
        Odoo-->>Nginx: HTML response
        Nginx-->>Client: 200
    else WebSocket (Chat/Notifications)
        Client->>Nginx: Upgrade: websocket
        Nginx->>WS: proxy_pass :8072
        WS-->>Client: 101 Switching Protocols
        loop Real-time messages
            WS-->>Client: Push notification
        end
    else Login
        Nginx->>Nginx: Rate limit check (5 req/s)
        Nginx->>Odoo: POST /web/login
        Odoo->>DB: Verify credentials
        DB-->>Odoo: User record
        Odoo-->>Client: Redirect + MFA prompt
    end
```

## Network Policies (Kubernetes)

```mermaid
graph LR
    Internet["Internet"] -->|":443"| Route["OpenShift Router"]
    Route -->|":8080"| Nginx["Nginx Pod"]
    Nginx -->|":8069, :8072"| Odoo["Odoo Pods"]
    Odoo -->|":5432"| PG["PostgreSQL Pod"]
    
    style Internet fill:#f66,stroke:#333
    style Nginx fill:#4a9,stroke:#333
    style Odoo fill:#49a,stroke:#333
    style PG fill:#a94,stroke:#333
    
    Nginx -.x.-|"BLOCKED"| PG
    Internet -.x.-|"BLOCKED"| Odoo
    Internet -.x.-|"BLOCKED"| PG
```
