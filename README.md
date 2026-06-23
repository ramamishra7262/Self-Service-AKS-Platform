# Self-Service AKS Platform

> **Enterprise Internal Developer Platform (IDP) on Azure Kubernetes Service**
> Principal Platform Engineering | Azure Cloud Architecture | GitOps | Platform Engineering

[![Terraform](https://img.shields.io/badge/Terraform-1.7+-7B42BC?logo=terraform)](https://www.terraform.io/)
[![AKS](https://img.shields.io/badge/AKS-1.29-0089D6?logo=microsoft-azure)](https://azure.microsoft.com/en-us/products/kubernetes-service)
[![ArgoCD](https://img.shields.io/badge/ArgoCD-2.10-EF7B4D?logo=argo)](https://argoproj.github.io/cd/)
[![Helm](https://img.shields.io/badge/Helm-3.14-0F1689?logo=helm)](https://helm.sh/)
[![License](https://img.shields.io/badge/License-MIT-blue.svg)](LICENSE)

---

## Overview

The **Self-Service AKS Platform** is a production-grade Internal Developer Platform (IDP) that empowers developers to onboard, deploy, and operate applications on Azure Kubernetes Service **without requiring direct platform team intervention**.

Developers submit a single YAML configuration file. The platform automatically provisions all required Kubernetes resources, enforces enterprise security and governance policies, configures observability, and wires up GitOps workflows — across **dev, qa, uat, and prod** environments.

---

## Architecture

```
┌─────────────────────────────────────────────────────────────────────────────┐
│                        SELF-SERVICE AKS PLATFORM                           │
├─────────────────────────────────────────────────────────────────────────────┤
│                                                                             │
│   Developer                GitOps Repo           AKS Cluster               │
│   ─────────                ───────────           ───────────               │
│   app-config.yaml  ──►  ArgoCD AppSet  ──►  Namespace + RBAC              │
│                                         ──►  Deployment + HPA             │
│                                         ──►  Service + Ingress            │
│                                         ──►  TLS (cert-manager)          │
│                                         ──►  DNS (external-dns)          │
│                                         ──►  Secrets (KV CSI)            │
│                                         ──►  Monitoring (Prometheus)     │
│                                         ──►  Logging (Loki)              │
│                                                                             │
│   Azure Control Plane                                                       │
│   ──────────────────                                                        │
│   AAD + RBAC  ──►  Managed Identity  ──►  Key Vault  ──►  ACR            │
│                                                                             │
│   Observability Stack                                                       │
│   ─────────────────                                                         │
│   Prometheus ──► Grafana   Loki ──► Grafana   OTel ──► App Insights      │
│                                                                             │
└─────────────────────────────────────────────────────────────────────────────┘
```

---

## Repository Structure

```
self-service-aks-platform/
├── README.md
├── docs/
│   ├── ARCHITECTURE.md              # High-Level Design
│   ├── LLD.md                       # Low-Level Design
│   ├── SECURITY.md                  # Security Architecture
│   ├── OBSERVABILITY.md             # Monitoring Architecture
│   ├── COST_ESTIMATION.md           # Cost Model
│   └── PRODUCTION_CHECKLIST.md     # Hardening Checklist
│
├── terraform/
│   ├── environments/
│   │   ├── dev/
│   │   │   ├── main.tf
│   │   │   ├── variables.tf
│   │   │   ├── outputs.tf
│   │   │   ├── terraform.tfvars
│   │   │   └── backend.tf
│   │   ├── qa/
│   │   ├── uat/
│   │   └── prod/
│   └── modules/
│       ├── aks/
│       ├── networking/
│       ├── acr/
│       ├── keyvault/
│       ├── managed-identity/
│       ├── log-analytics/
│       └── storage/
│
├── platform/
│   ├── bootstrap/                   # Cluster bootstrap (ArgoCD App-of-Apps)
│   ├── components/                  # Platform component Helm values
│   │   ├── nginx-ingress/
│   │   ├── cert-manager/
│   │   ├── external-dns/
│   │   ├── argocd/
│   │   ├── prometheus-stack/
│   │   ├── loki-stack/
│   │   ├── keda/
│   │   └── secrets-store-csi/
│   └── policies/                    # Kyverno admission policies
│
├── charts/
│   └── app-template/                # Self-service application Helm chart
│       ├── Chart.yaml
│       ├── values.yaml
│       └── templates/
│
├── gitops/
│   ├── argocd/
│   │   ├── projects/
│   │   ├── applicationsets/
│   │   └── app-of-apps/
│   └── kustomize/
│       ├── base/
│       └── overlays/
│
├── pipelines/
│   ├── terraform/
│   │   ├── validate.yaml
│   │   ├── plan.yaml
│   │   └── apply.yaml
│   └── application/
│       ├── build-push.yaml
│       ├── helm-lint.yaml
│       ├── security-scan.yaml
│       └── gitops-deploy.yaml
│
├── backstage/
│   ├── catalog-info.yaml
│   ├── app-config.yaml
│   └── templates/
│       └── new-application/
│
├── scripts/
│   ├── onboard-app.sh
│   ├── bootstrap-cluster.sh
│   └── rotate-secrets.sh
│
└── operator/
    └── self-service-operator/       # Custom Kubernetes Operator (CRD-based)
        ├── manifests/
        └── src/
```

---

## Quick Start

### Prerequisites

| Tool | Version | Purpose |
|------|---------|---------|
| Azure CLI | >= 2.55 | Azure authentication |
| Terraform | >= 1.7 | Infrastructure provisioning |
| kubectl | >= 1.29 | Kubernetes management |
| Helm | >= 3.14 | Chart management |
| ArgoCD CLI | >= 2.10 | GitOps operations |

### 1. Bootstrap Infrastructure

```bash
# Authenticate to Azure
az login
az account set --subscription "<SUBSCRIPTION_ID>"

# Initialize Terraform remote state
cd terraform/environments/dev
terraform init \
  -backend-config="resource_group_name=rg-tfstate-dev" \
  -backend-config="storage_account_name=sttfstatedev001" \
  -backend-config="container_name=tfstate" \
  -backend-config="key=aks-platform/dev.tfstate"

# Plan and apply
terraform plan -var-file="terraform.tfvars" -out=tfplan
terraform apply tfplan
```

### 2. Bootstrap Cluster

```bash
# Get AKS credentials
az aks get-credentials \
  --resource-group rg-aks-dev-eastus \
  --name aks-dev-eastus-001 \
  --overwrite-existing

# Bootstrap platform components via ArgoCD App-of-Apps
kubectl apply -f platform/bootstrap/app-of-apps.yaml

# Wait for ArgoCD
kubectl wait --for=condition=available deployment/argocd-server \
  -n argocd --timeout=300s
```

### 3. Onboard an Application

Create `my-app-config.yaml`:

```yaml
apiVersion: platform.company.io/v1alpha1
kind: Application
metadata:
  name: payment-api
spec:
  environment: dev
  team: payments-team
  owner: developer@company.com
  runtime:
    cpu: 500m
    memory: 1Gi
    replicas: 2
  ingress:
    enabled: true
    host: payment-api.dev.company.com
    tls: true
  database:
    type: postgres
    size: small
  monitoring:
    enabled: true
    alerts: true
  image:
    repository: acrdeveastus001.azurecr.io/payment-api
    tag: "1.0.0"
```

```bash
kubectl apply -f my-app-config.yaml -n platform-system
kubectl get application payment-api -n platform-system -w
```

**The platform automatically provisions:**
- Namespace with labels and annotations
- ServiceAccount with Workload Identity federation
- Deployment with resource limits, pod security context, liveness/readiness probes
- HorizontalPodAutoscaler via KEDA
- Service (ClusterIP)
- Ingress with TLS (cert-manager) and DNS (external-dns)
- Key Vault secret bindings via CSI driver
- Prometheus ServiceMonitor + Grafana dashboard
- Loki log routing and structured log labels
- NetworkPolicy (zero-trust: deny-all + allow required traffic)
- PodDisruptionBudget (minAvailable: 1)
- ResourceQuota and LimitRange per namespace

---

## Platform Components

| Component | Version | Namespace | Purpose |
|-----------|---------|-----------|---------|
| NGINX Ingress Controller | 1.9.x | ingress-nginx | HTTP/HTTPS traffic routing |
| Cert-Manager | 1.14.x | cert-manager | Automated TLS certificates |
| External-DNS | 0.14.x | external-dns | Azure DNS record management |
| ArgoCD | 2.10.x | argocd | GitOps continuous delivery |
| Prometheus Stack | 57.x | monitoring | Metrics collection & alerting |
| Grafana | 10.x | monitoring | Metrics & log visualization |
| Loki Stack | 2.9.x | monitoring | Log aggregation |
| KEDA | 2.13.x | keda | Event-driven autoscaling |
| Secrets Store CSI | 1.4.x | kube-system | Secret injection from Key Vault |
| Azure Key Vault Provider | 1.5.x | kube-system | AKV integration |
| Metrics Server | 0.7.x | kube-system | Resource metrics API |
| Kyverno | 1.12.x | kyverno | Policy-as-code enforcement |

---

## Environments

| Environment | AKS Tier | Node SKU | Min Nodes | Max Nodes | HA Zones | SLA |
|-------------|----------|----------|-----------|-----------|----------|-----|
| dev | Free | Standard_D4s_v5 | 2 | 5 | No | Best-effort |
| qa | Standard | Standard_D4s_v5 | 2 | 8 | No | 99.9% |
| uat | Standard | Standard_D8s_v5 | 3 | 10 | Yes (1,2,3) | 99.95% |
| prod | Standard | Standard_D8s_v5 | 5 | 20 | Yes (1,2,3) | 99.99% |

---

## Security Architecture

| Control | Implementation | Standard |
|---------|---------------|----------|
| Identity & Access | Azure AD + OIDC | Zero-trust |
| Pod Identity | Workload Identity (no secrets in pods) | CIS AKS |
| RBAC | Namespace-scoped roles per team | PoLP |
| Network | Zero-trust NetworkPolicy (deny-all default) | NIST |
| Pod Security | `restricted` PSS via Kyverno | NSA/CISA |
| Image Registry | Private ACR + Defender scanning | CIS |
| Secret Management | Azure Key Vault via CSI (no K8s secrets) | CIS |
| Admission Control | Kyverno policies (registry, limits, labels) | OWASP |
| API Server | Private endpoint only | CIS AKS |
| Audit Logging | Azure Monitor + Log Analytics | SOC 2 |

---

## Observability

- **Metrics**: Prometheus → Grafana dashboards (per-app + platform overview)
- **Logs**: Fluent Bit → Loki → Grafana (structured JSON, correlated with traces)
- **Traces**: OpenTelemetry SDK → Azure Application Insights
- **Alerts**: AlertManager → PagerDuty / Microsoft Teams webhook
- **SLO Tracking**: Sloth-generated Prometheus recording rules
- **Platform Health**: Blackbox Exporter synthetic probes

---

## Contributing

All platform changes go through GitOps — no direct `kubectl apply` in production. See [docs/CONTRIBUTING.md](docs/CONTRIBUTING.md).

---

## License

MIT — see [LICENSE](LICENSE).

---

*Designed following the Azure Well-Architected Framework, CNCF best practices, and Platform Engineering principles (Gartner IDP model).*
