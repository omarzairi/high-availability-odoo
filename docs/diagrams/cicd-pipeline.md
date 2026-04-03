# CI/CD Pipeline Diagram

```mermaid
flowchart LR
    subgraph "Developer"
        Dev["git push"]
    end

    subgraph "GitHub"
        PR["Pull Request"]
        Main["main branch"]
        
        subgraph "GitHub Actions"
            Lint["Lint<br/>(Hadolint, ShellCheck,<br/>Flake8, Kustomize)"]
            Build["Build &<br/>Integration Test"]
            Push["Push to GHCR"]
            Promote["Manual Promote<br/>(validation / production)"]
        end
        
        GHCR["GHCR<br/>Container Registry"]
    end

    subgraph "OpenShift"
        subgraph "Argo CD"
            Sync["GitOps Sync"]
        end
        
        CRC["CRC<br/>(Validation)"]
        ARO["ARO<br/>(Production)"]
    end

    Dev --> PR
    PR --> Lint
    Lint --> Build
    PR -->|"merge"| Main
    Main --> Lint
    Build --> Push
    Push --> GHCR
    Promote --> GHCR

    GHCR -.-> CRC
    GHCR -.-> ARO
    
    Sync -.->|"watch"| Main
    Sync --> CRC
    Sync --> ARO
```

## Tag Promotion Flow

```mermaid
flowchart TD
    A["develop branch push"] -->|"auto"| B["ghcr.io/.../fly-erp-odoo:develop"]
    C["main branch push"] -->|"auto"| D["ghcr.io/.../fly-erp-odoo:main"]
    C -->|"auto"| E["ghcr.io/.../fly-erp-odoo:latest"]
    D -->|"manual promote"| F["ghcr.io/.../fly-erp-odoo:validation"]
    D -->|"manual promote"| G["ghcr.io/.../fly-erp-odoo:production"]
    
    F -->|"Argo CD sync"| H["CRC Cluster"]
    G -->|"Argo CD sync"| I["ARO Cluster"]
```
