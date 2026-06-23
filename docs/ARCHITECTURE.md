# Self-Service AKS Platform — High-Level Architecture

**Document Version:** 1.0
**Classification:** Internal
**Owner:** Platform Engineering Team
**Last Updated:** June 2026

---

## 1. Executive Summary

The Self-Service AKS Platform is an Internal Developer Platform (IDP) built on Azure Kubernetes Service that implements a **Platform-as-a-Product** model. It enables product engineering teams to deploy and operate cloud-native applications through a declarative self-service interface without requiring direct platform team intervention.

The platform reduces developer cognitive load by abstracting infrastructure complexity behind a simple YAML contract while enforcing enterprise-grade security, compliance, and operational standards automatically.

**Key outcomes:**
- Average application onboarding time reduced from **3 days → 30 minutes**
- Platform team toil reduced by **~70%** (fewer manual provisioning tickets)
- 100% of production workloads enforce Pod Security Standards (Restricted profile)
- Full GitOps audit trail for every deployment event

---

## 2. Architecture Principles

The platform is designed around the following principles drawn from the Azure Well-Architected Framework, CNCF Platform Engineering Maturity Model, and Gartner IDP guidance:

**Golden Path over Golden Cage** — The platform provides a well-lit path for 80% of workloads. Teams with genuine edge cases can escape the abstraction with explicit opt-outs, subject to security review.

**Policy as Code, not Process** — Security controls are implemented as machine-enforceable policies (Kyverno), not human approval gates. Compliant by default.

**GitOps as the Control Plane** — The GitOps repository is the single source of truth. No imperative `kubectl apply` in any environment above dev. ArgoCD continuously reconciles desired state.

**Immutable Infrastructure** — Images are signed and scanned. Node OS disks are ephemeral. No configuration drift.

**Observability by Default** — Every platform-managed application gets metrics, logs, traces, and alerts without developer configuration.

---

## 3. High-Level Architecture

```
┌──────────────────────────────────────────────────────────────────────────────────┐
│                           AZURE SUBSCRIPTION                                     │
│                                                                                  │
│  ┌──────────────────────┐    ┌────────────────────────────────────────────────┐ │
│  │   DEVELOPER PLANE     │    │           AZURE CONTROL PLANE                  │ │
│  │                      │    │                                                │ │
│  │  Developer submits   │    │  ┌──────────┐  ┌──────────┐  ┌─────────────┐ │ │
│  │  app-config.yaml     │    │  │ Azure AD │  │ Key Vault│  │  ACR        │ │ │
│  │        │             │    │  │ (OIDC)   │  │ (Secrets)│  │  (Images)   │ │ │
│  │        ▼             │    │  └────┬─────┘  └────┬─────┘  └──────┬──────┘ │ │
│  │  GitHub PR → GitOps  │    │       │              │               │        │ │
│  │  Repo                │    │  ┌────▼──────────────▼───────────────▼──────┐ │ │
│  └──────────────────────┘    │  │         PRIVATE AKS CLUSTER              │ │ │
│                              │  │                                           │ │ │
│  ┌──────────────────────┐    │  │  ┌─────────────────────────────────────┐ │ │ │
│  │   GITOPS REPO         │    │  │  │        SYSTEM NODE POOL             │ │ │ │
│  │                      │    │  │  │  ArgoCD  │ Prometheus │ NGINX       │ │ │ │
│  │  environments/       │    │  │  │  Operator│ Grafana    │ cert-manager│ │ │ │
│  │    dev/apps/         │───►│  │  │  Loki    │ KEDA       │ external-dns│ │ │ │
│  │    qa/apps/          │    │  │  └─────────────────────────────────────┘ │ │ │
│  │    uat/apps/         │    │  │                                           │ │ │
│  │    prod/apps/        │    │  │  ┌─────────────────────────────────────┐ │ │ │
│  └──────────────────────┘    │  │  │        USER NODE POOL               │ │ │ │
│                              │  │  │                                     │ │ │ │
│  ┌──────────────────────┐    │  │  │  payment-api-dev  │  user-svc-dev  │ │ │ │
│  │   BACKSTAGE IDP       │    │  │  │  notification-dev │  orders-dev   │ │ │ │
│  │                      │    │  │  └─────────────────────────────────────┘ │ │ │
│  │  Service Catalog     │    │  │                                           │ │ │
│  │  App Templates       │    │  └──────────────────────┬────────────────────┘ │ │
│  │  Deployment View     │    │                         │                      │ │
│  └──────────────────────┘    │  ┌──────────────────────▼────────────────────┐ │ │
│                              │  │         AZURE VIRTUAL NETWORK              │ │ │
│                              │  │  snet-aks-system │ snet-aks-user │ snet-pe │ │ │
│                              │  └──────────────────────────────────────────┘ │ │
│                              │                                                │ │
│                              │  ┌──────────────────────────────────────────┐ │ │
│                              │  │         LOG ANALYTICS WORKSPACE           │ │ │
│                              │  │  AKS Diagnostics │ App Insights │ NSG Flow│ │ │
│                              │  └──────────────────────────────────────────┘ │ │
│                              └────────────────────────────────────────────────┘ │
└──────────────────────────────────────────────────────────────────────────────────┘
```

---

## 4. Component Overview

### 4.1 Infrastructure Layer (Terraform)

All Azure infrastructure is provisioned and managed via Terraform with a modular, environment-parameterized structure.

**Core Infrastructure Components:**

| Component | Module | Purpose |
|-----------|--------|---------|
| Resource Groups | N/A (root) | Logical grouping: AKS, Networking, Shared |
| Virtual Network | `modules/networking` | Isolated VNet with three subnets |
| Private AKS Cluster | `modules/aks` | Single-tenant Kubernetes cluster |
| Azure Container Registry | `modules/acr` | Private image registry with geo-replication |
| Azure Key Vault | `modules/keyvault` | Secret storage with RBAC + private endpoint |
| Managed Identities | `modules/managed-identity` | Control-plane + Kubelet identity |
| Log Analytics Workspace | `modules/log-analytics` | Centralized log and metric store |
| Application Insights | `modules/log-analytics` | APM for applications |
| Storage Accounts | `modules/storage` | ArgoCD artifacts, Terraform state |

**AKS Configuration Highlights:**
- Private cluster (API server not publicly exposed)
- Azure CNI Overlay networking
- AAD-integrated with Azure RBAC enabled
- Local account disabled (all access via AAD)
- OIDC issuer + Workload Identity enabled
- Automatic patch upgrades
- Ephemeral OS disks for nodes
- Availability zones for uat/prod

### 4.2 Platform Layer (Kubernetes)

Platform components are installed and managed via ArgoCD App-of-Apps pattern.

**Admission & Policy:**
Kyverno enforces 6 cluster-wide policies: resource limits required, no `latest` tags in prod, approved registry only, required platform labels, no privileged containers, and auto-injection of monitoring annotations.

**Ingress & TLS:**
NGINX Ingress Controller (internal load balancer) handles north-south traffic. cert-manager automates Let's Encrypt certificate issuance via Azure DNS challenge. External-DNS keeps Azure DNS zones synchronized with Ingress hostnames.

**Secret Management:**
The Secrets Store CSI Driver with Azure Key Vault Provider mounts secrets directly into pods as volume-mounted files, with optional sync to Kubernetes secrets. All sensitive data lives in Azure Key Vault — no Kubernetes Secret for database passwords or API keys.

**Autoscaling:**
KEDA provides event-driven autoscaling beyond what HPA offers natively: scale on CPU/memory, Azure Service Bus queue depth, HTTP request rate, Prometheus queries, and custom metrics.

**Observability Stack:**
- Prometheus (kube-prometheus-stack): scrapes all platform and application metrics
- Grafana: platform health dashboards + per-app dashboards auto-provisioned via ConfigMap sidecar
- Loki + Fluent Bit: structured log aggregation; developers query via Grafana
- AlertManager: routes critical alerts to PagerDuty, warnings to Teams

### 4.3 Self-Service Layer

**Custom Resource Definition:**
Developers declare intent via the `platform.company.io/v1alpha1 Application` CRD. The self-service operator watches for new/updated Application resources and reconciles all dependent Kubernetes objects.

**Self-Service Operator reconciliation loop:**
1. Validate Application spec (webhook admission)
2. Create/update namespace with required labels and PSS enforcement
3. Create ServiceAccount with Workload Identity annotation
4. Generate ArgoCD Application pointing to `charts/app-template` with app-specific values
5. Create ResourceQuota and LimitRange in namespace
6. Create default NetworkPolicy (deny-all + allow ingress from nginx + monitoring)
7. Set status.phase to Ready and update status.ingressURL
8. Emit Kubernetes events for audit trail

**GitOps Promotion Flow:**
```
Developer PR (app code) → CI Pipeline
  → Build + Test + Scan
  → Push signed image to ACR
  → Commit new image tag to GitOps repo (environments/dev/apps/<app>/values.yaml)
  → ArgoCD detects change → Sync to dev namespace
  
Platform team promotes:
  → Copy/merge values.yaml from dev/ to qa/ → ArgoCD sync to qa
  → Gate: Automated integration tests pass
  → Copy values.yaml to uat/ → ArgoCD sync (manual approval)
  → Gate: UAT sign-off
  → Copy values.yaml to prod/ → ArgoCD sync (change management approval)
```

---

## 5. Network Architecture

```
Internet
    │
    ▼
Azure Application Gateway / Front Door (optional WAF)
    │
    ▼
Internal Load Balancer (NGINX Ingress)
 10.10.4.x
    │
    ▼
snet-aks-user (10.10.4.0/22)
    │  App pods on Azure CNI Overlay (192.168.x.x)
    │
    ├── snet-aks-system (10.10.0.0/22)  — Platform pods
    │
    └── snet-pe (10.10.8.0/24)  — Private Endpoints
         ├── pe-acr   → ACR (privatelink.azurecr.io)
         ├── pe-kv    → Key Vault (privatelink.vaultcore.azure.net)
         └── pe-st    → Storage (privatelink.blob.core.windows.net)
```

All outbound traffic routes through an Azure NAT Gateway or User-Defined Route to a firewall (Azure Firewall / NVA) in hub VNet. The AKS cluster uses `outboundType: userDefinedRouting`.

Zero-trust pod networking: Kyverno + Azure Network Policy enforce NetworkPolicy on every namespace. Default deny-all; only whitelisted traffic is permitted.

---

## 6. Security Architecture

See [SECURITY.md](SECURITY.md) for full detail. Key controls:

| Threat | Control |
|--------|---------|
| Compromised developer credential | AAD Conditional Access + MFA required for cluster access |
| Pod escaping to host | `restricted` PodSecurityStandards, no privileged containers |
| Lateral movement between pods | NetworkPolicy deny-all default per namespace |
| Secrets in environment variables | Azure Key Vault CSI driver, no raw K8s secrets |
| Supply chain attack | Trivy scan in CI, Notation image signing, ACR trusted registry |
| Misconfigured workload | Kyverno admission policies, OPA/Gatekeeper fallback |
| Excessive RBAC permissions | Namespace-scoped roles only, no cluster-admin for devs |
| API server exposure | Private cluster, authorized IP ranges only |

---

## 7. Multi-Environment Strategy

| Attribute | dev | qa | uat | prod |
|-----------|-----|----|-----|------|
| Cluster Tier | Free | Standard | Standard | Standard |
| Node Zones | None | None | 3 | 3 |
| Auto-sync | Yes | Yes | No | No |
| Change Approval | None | None | Manual | Change Mgmt |
| SLO | Best effort | 99.9% | 99.95% | 99.99% |
| Data Classification | Dev/Synthetic | Dev/Synthetic | Staging/Anonymized | Production |
| Backup | No | No | Yes (daily) | Yes (hourly) |
| WAF | No | No | Yes | Yes |

---

## 8. Disaster Recovery

| Component | RTO | RPO | Strategy |
|-----------|-----|-----|----------|
| AKS Cluster | 30 min | 0 (GitOps) | Re-deploy from GitOps repo |
| ACR | 5 min | 5 min | Geo-replication to secondary region |
| Key Vault | 5 min | 1 min | Soft-delete + geo-redundancy |
| Application Data | App-specific | App-specific | Managed by app team |
| DNS | < 1 min | 0 | Azure DNS is globally redundant |

Since all cluster state is defined in Git (GitOps), cluster reconstruction is a `terraform apply` + `kubectl apply -f platform/bootstrap/app-of-apps.yaml`. ArgoCD reconciles all applications automatically.

---

## 9. Cost Architecture

See [COST_ESTIMATION.md](COST_ESTIMATION.md) for detailed breakdown. Estimated monthly costs:

| Environment | Estimated Monthly (USD) |
|-------------|------------------------|
| dev | ~$800 |
| qa | ~$1,200 |
| uat | ~$2,400 |
| prod | ~$5,500 |
| **Total** | **~$9,900/month** |

Cost optimization levers: cluster autoscaler (scale-to-zero in dev overnight), spot node pools for non-prod, ACR geo-replication only in prod, reserved instances for prod nodes.

---

*This document is maintained by the Platform Engineering team. For changes, submit a PR and request review from `@platform-team`.*
