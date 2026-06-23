# ============================================================
# DEV Environment Variables
# ============================================================

variable "subscription_id" {
  description = "Azure Subscription ID"
  type        = string
}

variable "tenant_id" {
  description = "Azure AD Tenant ID"
  type        = string
}

variable "environment" {
  description = "Deployment environment"
  type        = string
  default     = "dev"
  validation {
    condition     = contains(["dev", "qa", "uat", "prod"], var.environment)
    error_message = "Environment must be one of: dev, qa, uat, prod."
  }
}

variable "location" {
  description = "Azure region"
  type        = string
  default     = "eastus"
}

variable "location_short" {
  description = "Short code for location (used in resource naming)"
  type        = string
  default     = "eastus"
}

variable "kubernetes_version" {
  description = "Kubernetes version for AKS"
  type        = string
  default     = "1.29"
}

variable "aks_sku_tier" {
  description = "AKS pricing tier: Free, Standard"
  type        = string
  default     = "Free"
}

# ─────────── Networking ───────────

variable "vnet_address_space" {
  description = "VNet address space"
  type        = list(string)
  default     = ["10.10.0.0/16"]
}

variable "subnet_aks_system_cidr" {
  description = "CIDR for AKS system node pool subnet"
  type        = string
  default     = "10.10.0.0/22"
}

variable "subnet_aks_user_cidr" {
  description = "CIDR for AKS user node pool subnet"
  type        = string
  default     = "10.10.4.0/22"
}

variable "subnet_pe_cidr" {
  description = "CIDR for private endpoints subnet"
  type        = string
  default     = "10.10.8.0/24"
}

variable "pod_cidr" {
  description = "Pod CIDR (Azure CNI Overlay)"
  type        = string
  default     = "192.168.0.0/16"
}

variable "service_cidr" {
  description = "Kubernetes service CIDR"
  type        = string
  default     = "10.0.0.0/16"
}

variable "dns_service_ip" {
  description = "DNS service IP (must be within service_cidr)"
  type        = string
  default     = "10.0.0.10"
}

# ─────────── Node Pools ───────────

variable "system_node_count" {
  description = "Initial system node pool count"
  type        = number
  default     = 2
}

variable "system_node_min" {
  description = "Minimum system nodes (autoscaler)"
  type        = number
  default     = 2
}

variable "system_node_max" {
  description = "Maximum system nodes (autoscaler)"
  type        = number
  default     = 5
}

variable "system_node_vm_size" {
  description = "VM SKU for system nodes"
  type        = string
  default     = "Standard_D4s_v5"
}

variable "availability_zones" {
  description = "Availability zones for node pools"
  type        = list(string)
  default     = []  # dev: no zones; prod: ["1","2","3"]
}

variable "user_node_pools" {
  description = "Map of additional user node pool configurations"
  type = map(object({
    vm_size            = string
    node_count         = number
    min_count          = number
    max_count          = number
    os_disk_size_gb    = number
    os_disk_type       = string
    availability_zones = list(string)
    node_labels        = map(string)
    node_taints        = list(string)
    subnet_id          = optional(string)
  }))
  default = {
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
}

# ─────────── ACR ───────────

variable "acr_sku" {
  description = "ACR SKU: Basic, Standard, Premium"
  type        = string
  default     = "Standard"
}

variable "acr_geo_replications" {
  description = "ACR geo-replication locations"
  type        = list(string)
  default     = []
}

# ─────────── AAD ───────────

variable "aad_admin_group_ids" {
  description = "Azure AD group IDs for AKS cluster admin access"
  type        = list(string)
  default     = []
}

# ─────────── Observability ───────────

variable "log_retention_days" {
  description = "Log Analytics workspace data retention in days"
  type        = number
  default     = 30
}

# ─────────── Tags ───────────

variable "tags" {
  description = "Additional resource tags"
  type        = map(string)
  default = {
    cost_center  = "platform-engineering"
    business_unit = "technology"
  }
}
