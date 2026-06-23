# ============================================================
# DEV Environment — Terraform Variable Values
# ============================================================
# NOTE: subscription_id and tenant_id injected via CI/CD pipeline
# environment variables — do not commit sensitive values.

environment    = "dev"
location       = "eastus"
location_short = "eastus"

# ─────────── Kubernetes ───────────
kubernetes_version = "1.29"
aks_sku_tier       = "Free"

# ─────────── Networking ───────────
vnet_address_space     = ["10.10.0.0/16"]
subnet_aks_system_cidr = "10.10.0.0/22"
subnet_aks_user_cidr   = "10.10.4.0/22"
subnet_pe_cidr         = "10.10.8.0/24"
pod_cidr               = "192.168.0.0/16"
service_cidr           = "10.0.0.0/16"
dns_service_ip         = "10.0.0.10"

# ─────────── Node Pools ───────────
system_node_count   = 2
system_node_min     = 2
system_node_max     = 5
system_node_vm_size = "Standard_D4s_v5"
availability_zones  = []   # No HA zones in dev

user_node_pools = {
  workload = {
    vm_size            = "Standard_D4s_v5"
    node_count         = 2
    min_count          = 2
    max_count          = 8
    os_disk_size_gb    = 128
    os_disk_type       = "Ephemeral"
    availability_zones = []
    node_labels        = { "node-role" = "workload" }
    node_taints        = []
    subnet_id          = null
  }
}

# ─────────── ACR ───────────
acr_sku              = "Standard"
acr_geo_replications = []

# ─────────── AAD ───────────
aad_admin_group_ids = [
  # "00000000-0000-0000-0000-000000000000"  # platform-admins AAD group
]

# ─────────── Observability ───────────
log_retention_days = 30

# ─────────── Tags ───────────
tags = {
  cost_center   = "platform-engineering"
  business_unit = "technology"
  owner         = "platform-team@company.com"
}
