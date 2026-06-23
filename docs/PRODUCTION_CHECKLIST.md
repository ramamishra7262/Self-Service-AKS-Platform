# Production Hardening Checklist

**Self-Service AKS Platform — Production Readiness**
Track status: ✅ Done | 🔄 In Progress | ❌ Not Started | N/A Not Applicable

---

## 1. Azure Infrastructure

### Identity & Access
- ✅ All cluster access via Azure AD — local accounts disabled
- ✅ Managed Identities for all Azure service access (no client secrets)
- ✅ Workload Identity (OIDC federation) enabled for pod-level Azure access
- ✅ Principle of Least Privilege on all role assignments
- ✅ AAD Conditional Access policy enforced for cluster access
- ✅ PIM (Privileged Identity Management) for just-in-time platform admin access
- ❌ Regular access reviews scheduled (quarterly) in AAD

### Networking
- ✅ Private AKS cluster (API server on private endpoint)
- ✅ All Azure PaaS services (ACR, Key Vault, Storage) on private endpoints
- ✅ UDR configured — outbound traffic via Azure Firewall / NVA
- ✅ NSG on all subnets with deny-all default
- ✅ Azure DDoS Standard enabled on VNet
- ✅ No public IP on nodes or pods
- 🔄 Azure Firewall FQDN allowlist documented and applied
- ❌ Network Watcher flow logs enabled and sent to SIEM

### Data Protection
- ✅ Azure Key Vault with purge protection and soft-delete (90 days)
- ✅ Key Vault RBAC authorization (not legacy access policies)
- ✅ ACR content trust (Notation image signing) enabled
- ✅ Storage accounts encrypted with customer-managed keys (CMK)
- ✅ Log Analytics workspace data encrypted at rest
- ❌ CMK rotation schedule documented and automated

### Resilience
- ✅ AKS node pools span 3 availability zones (prod/uat)
- ✅ System node pool isolated with CriticalAddonsOnly taint
- ✅ Cluster autoscaler enabled with min/max configured
- ✅ Node upgrade strategy: max-surge 33%, no downtime
- ✅ Automatic patch channel configured
- ✅ Azure Monitor alerts on node pool utilization
- 🔄 Chaos engineering runbook (Azure Chaos Studio)

---

## 2. Kubernetes Security

### Pod Security
- ✅ Pod Security Standards: `restricted` enforced on all app namespaces
- ✅ `runAsNonRoot: true` on all platform pods
- ✅ `readOnlyRootFilesystem: true` on all platform pods
- ✅ `allowPrivilegeEscalation: false` on all containers
- ✅ Capabilities: `drop: [ALL]` on all containers
- ✅ Seccomp profile: `RuntimeDefault` on all pods
- ✅ No `hostNetwork`, `hostPID`, `hostIPC` in workloads
- ✅ Kyverno policies enforce all of the above on admission

### RBAC
- ✅ No ClusterAdmin for developer service accounts
- ✅ Namespace-scoped roles per team (not cluster-wide)
- ✅ Azure RBAC for Kubernetes authorization enabled
- ✅ No wildcards (`*`) in verb/resource lists for developer roles
- ✅ ServiceAccount tokens: `automountServiceAccountToken: false` by default
- ✅ RBAC audit logging enabled to Log Analytics

### Network Security
- ✅ Default-deny NetworkPolicy in all app namespaces
- ✅ Explicit allow rules for ingress (nginx) and monitoring (prometheus)
- ✅ Egress restricted: only required ports allowed
- ✅ DNS (port 53 UDP/TCP) explicitly allowed in egress
- ✅ kube-system, argocd, monitoring namespace isolation policies

### Secrets Management
- ✅ No raw credentials in container environment variables
- ✅ All app secrets injected via Azure Key Vault CSI driver
- ✅ Secret Provider Class per application namespace
- ✅ Secret rotation enabled (2-minute polling interval)
- ✅ No Kubernetes Secrets used for sensitive data
- ✅ Kubernetes Secrets encrypted at rest (AKS managed)

### Image Security
- ✅ Images scanned with Trivy in CI pipeline (CRITICAL/HIGH fail build)
- ✅ Azure Defender for Containers enabled (runtime scanning)
- ✅ Images signed with Notation + Azure Key Vault signing key
- ✅ Only images from approved ACR allowed (Kyverno policy)
- ✅ No `latest` tag in uat/prod (Kyverno policy enforced)
- ✅ ACR vulnerability assessment enabled
- 🔄 SBOM generation in CI pipeline

### Admission Control
- ✅ Kyverno installed with HA (3 replicas)
- ✅ Policies: resource limits required, approved registry, required labels
- ✅ Policies: no privileged containers, no `latest` in prod
- ✅ Kyverno policy reports reviewed weekly
- 🔄 Falco runtime threat detection installed

---

## 3. GitOps & CI/CD

### Repository Security
- ✅ Main/prod branches protected (no direct push, PR required)
- ✅ Required reviewers on GitOps repo (min 2 platform team approvers)
- ✅ Signed commits required on GitOps repo
- ✅ Secrets in CI/CD stored in Azure DevOps Variable Groups (secret masked)
- ✅ Service connections use managed identity (no service principal secrets)
- ✅ Pipeline YAML stored in repo (not UI-defined)
- ❌ Dependabot / Renovatebot for automated dependency updates

### ArgoCD Security
- ✅ ArgoCD admin account disabled; only SSO (AAD) login
- ✅ RBAC configured: developer → read + sync; platform → full
- ✅ Repo server and application controller in separate pods
- ✅ ApplicationSet controllers in separate namespace
- ✅ ArgoCD resource tracking via label annotation (not UID)
- ✅ Sync windows: no production deployments on weekends
- ✅ ArgoCD notifications wired to Teams webhook

### CI/CD Hardening
- ✅ Pipeline agents are ephemeral (no persistent self-hosted agents in prod)
- ✅ No plaintext secrets in pipeline logs (secret variable groups)
- ✅ Container scanning (Trivy) gate in all app pipelines
- ✅ Checkov infrastructure scanning in Terraform pipeline
- ✅ Helm lint in all chart changes
- ✅ Separate service connections per environment
- ✅ Manual approval gate for uat → prod promotion

---

## 4. Observability

### Metrics & Alerts
- ✅ Prometheus scraping all platform components
- ✅ kube-state-metrics installed
- ✅ node-exporter installed on all nodes
- ✅ AlertManager configured with PagerDuty (critical) + Teams (warning)
- ✅ Dead man's switch alert (watchdog) for alerting pipeline health
- ✅ SLO recording rules via Sloth
- 🔄 Per-application SLO alerts (error rate, latency p99)
- ❌ Capacity planning alert (node pool > 70% scheduled utilization)

### Logging
- ✅ Fluent Bit deployed as DaemonSet, shipping to Loki
- ✅ Structured JSON logs required (Kyverno warn policy)
- ✅ AKS control plane logs → Log Analytics (kube-audit, kube-apiserver)
- ✅ Log Analytics workspace retention: 90 days hot, 365 days cold
- 🔄 Log-based alerts for auth failures, policy violations
- ❌ SIEM integration (Sentinel) for security log forwarding

### Tracing
- ✅ OpenTelemetry Operator installed
- ✅ Auto-instrumentation available for Java, Python, .NET, Node.js
- ✅ Traces shipped to Azure Application Insights
- 🔄 Distributed trace sampling configured (head-based 5%)

---

## 5. Operations

### Backup & Recovery
- ✅ Velero installed for namespace-level backup (daily, 30-day retention)
- ✅ Key Vault: soft-delete + purge protection
- ✅ ACR geo-replication to secondary region (prod)
- ✅ Terraform state in GRS Storage Account (prod)
- ✅ DR runbook documented and tested
- ❌ Quarterly DR drill scheduled

### Maintenance
- ✅ Maintenance windows configured (Sunday 02:00-04:00 UTC)
- ✅ Node image auto-upgrade enabled
- ✅ Kubernetes patch auto-upgrade enabled
- ✅ Platform component versions pinned in ArgoCD; upgrade via PR
- 🔄 Upgrade runbook for AKS minor version upgrades

### Compliance
- ✅ Azure Policy initiative assigned (CIS AKS Benchmark)
- ✅ Azure Defender for Containers enabled
- ✅ Resource tagging policy enforced (cost_center, environment, managed_by)
- ✅ All resource changes tracked via Terraform + Azure Activity Log
- ❌ SOC 2 Type II evidence collection configured
- ❌ GDPR data residency validated (data stays in region)

---

## 6. Documentation & Runbooks

- ✅ Architecture document (this repo: docs/ARCHITECTURE.md)
- ✅ Low-Level Design (docs/LLD.md)
- ✅ Developer onboarding guide (docs/DEVELOPER_GUIDE.md)
- ✅ Security architecture (docs/SECURITY.md)
- ✅ Cost model (docs/COST_ESTIMATION.md)
- 🔄 Incident response runbook (INC-01: cluster unreachable)
- 🔄 Runbook: certificate renewal failure
- 🔄 Runbook: ArgoCD out-of-sync escalation
- ❌ Platform SLA/SLO document published to developer portal
- ❌ Postmortem template and process documented

---

**Checklist Owner:** Platform Engineering Team
**Review Cadence:** Monthly (automated checks) + Quarterly (full review)
**Last Reviewed:** June 2026
