# Cost Estimation — Self-Service AKS Platform

**Region:** East US | **Currency:** USD | **As of:** June 2026
**Basis:** Azure public pricing; reserved instance discounts noted separately.

---

## Summary by Environment

| Environment | Compute | Networking | Storage & PaaS | Monitoring | **Monthly Total** |
|-------------|---------|------------|---------------|------------|------------------|
| dev | $350 | $50 | $120 | $80 | **$600** |
| qa | $500 | $70 | $150 | $80 | **$800** |
| uat | $1,200 | $150 | $280 | $120 | **$1,750** |
| prod | $3,200 | $400 | $800 | $300 | **$4,700** |
| Shared | — | — | $400 | — | **$400** |
| **Total** | | | | | **$8,250/month** |
| **With 1-yr Reserved** | | | | | **~$5,800/month (~30% savings)** |

---

## Detailed Breakdown

### DEV Environment (~$600/month)

**AKS Cluster**
| Resource | Config | Qty | Unit Price | Monthly |
|----------|--------|-----|-----------|---------|
| AKS Control Plane | Free tier | 1 | $0 | $0 |
| System nodes | Standard_D4s_v5 (4 vCPU, 16GB) | 2 | $140/node | $280 |
| User nodes | Standard_D4s_v5 | 2 | $140/node | $280 |
| **Subtotal** | | | | **$560** |

**Networking**
| Resource | Monthly |
|----------|---------|
| Internal Load Balancer | $20 |
| Egress bandwidth (50 GB) | $5 |
| Private DNS zones (4) | $5 |
| Private endpoints (4) | $20 |
| **Subtotal** | **$50** |

**Storage & PaaS**
| Resource | Config | Monthly |
|----------|--------|---------|
| ACR (Standard) | Included in prod ACR | $0 |
| Key Vault (Standard) | ~2,000 ops/day | $10 |
| Storage Account (LRS) | 100 GB | $5 |
| Log Analytics | 30 GB/month, 30-day retention | $60 |
| App Insights | ~5M events | $5 |
| **Subtotal** | | **$80** |

---

### PROD Environment (~$4,700/month)

**AKS Cluster**
| Resource | Config | Qty | Monthly |
|----------|--------|-----|---------|
| AKS Control Plane | Standard tier | 1 | $73 |
| System nodes | Standard_D8s_v5 (8 vCPU, 32GB), 3 zones | 3 | $840 |
| User nodes (general) | Standard_D8s_v5, 3 zones, min 5 max 20 | avg 8 | $2,240 |
| **Subtotal** | | | **$3,153** |

**Networking**
| Resource | Monthly |
|----------|---------|
| Internal Load Balancer | $20 |
| Azure Firewall (Standard) | $250 |
| Egress bandwidth (500 GB) | $50 |
| Private DNS zones (4) | $5 |
| Private endpoints (8) | $40 |
| Azure DDoS Standard | $30 |
| Front Door Standard | $35 |
| **Subtotal** | **$430** |

**Storage & PaaS**
| Resource | Config | Monthly |
|----------|--------|---------|
| ACR (Premium) | 500 GB storage + geo-replication | $320 |
| Key Vault (Premium) | HSM-backed, 50K ops/day | $80 |
| Storage Account (GRS) | 1 TB | $45 |
| Log Analytics | 100 GB/month, 90-day hot + 365 cold | $350 |
| App Insights | 50M events | $120 |
| Azure Defender for Containers | Per node | $60 |
| **Subtotal** | | **$975** |

---

## Cost Optimization Strategies

### Immediate (Month 1)
- **Auto-shutdown dev cluster overnight** — scale system node pool to 0 outside business hours → saves ~$200/month on dev
- **Spot node pools for dev/qa** — use spot VMs for user node pools → 60-80% savings on compute in non-prod
- **ACR Basic tier in dev** — Basic ACR is sufficient for dev/qa → saves $30/month

### Short Term (Month 2-3)
- **1-year Reserved Instances for prod** — ~30% savings on compute = ~$1,000/month saved
- **Cluster autoscaler tuning** — reduce scale-in cooldown, aggressive scale-down in dev
- **Log sampling in dev** — 10% log sampling in dev reduces Log Analytics costs 50%

### Long Term (Month 4+)
- **ARM-based nodes (Ampere Altra)** — Azure offers Dpsv5 ARM SKUs ~20% cheaper than x64 equivalent for CPU-bound workloads
- **Consolidate dev/qa** — run dev and qa in same cluster (separate node pools + namespaces) → eliminates one control plane
- **Kubecost integration** — per-team cost showback drives self-optimization behavior

### Estimated Monthly Savings

| Strategy | Monthly Saving |
|----------|---------------|
| Dev spot + auto-shutdown | $300 |
| Prod reserved instances (1yr) | $1,000 |
| ACR Basic in dev/qa | $30 |
| Log sampling non-prod | $80 |
| **Total potential saving** | **~$1,410/month** |

---

## Cost Allocation

All resources are tagged with:
- `cost_center`: maps to team budget code
- `environment`: dev / qa / uat / prod
- `project`: self-service-aks-platform
- `team`: owning team

Azure Cost Management + Billing is configured with:
- Budget alert at 80% and 100% of monthly budget
- Per-environment budget alerts
- Monthly cost report to platform and finance leads
- Kubecost (in-cluster) for per-namespace, per-team chargeback

---

*Estimates based on Azure public pricing as of June 2026. Actual costs will vary based on traffic, log volume, and autoscaler behavior. Review monthly using Azure Cost Analysis.*
