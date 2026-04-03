# Architecture Diagram — FLY Transport ERP

## Docker Compose (Development)

```mermaid
graph TB
    subgraph "Client"
        Browser["Browser (HTTPS)"]
    end

    subgraph "Rocky Linux VM"
        subgraph "Docker Compose"
            Nginx["Nginx<br/>Reverse Proxy<br/>:443 / :80"]
            Odoo["Odoo 17 CE<br/>Application<br/>:8069 / :8072"]
            PG["PostgreSQL 15<br/>Database<br/>:5432"]
        end
        
        subgraph "Volumes"
            V1["odoo-data<br/>(filestore)"]
            V2["pg-data<br/>(database)"]
            V3["backups"]
        end
        
        subgraph "Security"
            SELinux["SELinux (Enforcing)"]
            Firewalld["Firewalld"]
            F2B["Fail2ban"]
            AIDE["AIDE"]
        end
    end

    Browser -->|"TLS 1.2/1.3"| Nginx
    Nginx -->|":8069"| Odoo
    Nginx -->|":8072 (ws)"| Odoo
    Odoo -->|":5432"| PG
    Odoo --- V1
    PG --- V2
    PG --- V3
```

## OpenShift / Kubernetes (CRC / ARO)

```mermaid
graph TB
    subgraph "External"
        Client["Browser"]
    end

    subgraph "OpenShift Cluster"
        Route["OpenShift Route<br/>(Edge TLS)"]
        
        subgraph "fly-erp namespace"
            NginxDep["Nginx Deployment<br/>(1 replica)"]
            OdooDep["Odoo Deployment<br/>(2-6 replicas)<br/>+ HPA"]
            PGSts["PostgreSQL<br/>StatefulSet<br/>(1 replica)"]
            
            subgraph "Network Policies"
                NP1["nginx → odoo"]
                NP2["odoo → postgresql"]
            end
        end
        
        subgraph "PVCs"
            PVC1["postgresql-data"]
            PVC2["odoo-filestore (RWX)"]
        end
        
        subgraph "argocd namespace"
            ArgoCD["Argo CD<br/>(GitOps sync)"]
        end
    end

    subgraph "GitHub"
        Repo["odoo-erp repo"]
        GHA["GitHub Actions"]
        GHCR["GHCR<br/>(Container Registry)"]
    end

    Client -->|HTTPS| Route
    Route --> NginxDep
    NginxDep --> OdooDep
    OdooDep --> PGSts
    PGSts --- PVC1
    OdooDep --- PVC2
    ArgoCD -.->|"sync"| Repo
    GHA -->|"push"| GHCR
    OdooDep -.->|"pull"| GHCR
    Repo -->|"trigger"| GHA
```
