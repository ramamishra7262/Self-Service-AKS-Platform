variable "cluster_name"        { type = string }
variable "resource_group_name" { type = string }
variable "location"            { type = string }
variable "kubernetes_version"  { type = string }
variable "sku_tier"            { type = string; default = "Free" }
variable "private_cluster"     { type = bool; default = true }
variable "private_dns_zone_id" { type = string; default = "System" }
variable "local_account_disabled" { type = bool; default = true }
variable "vnet_subnet_id"      { type = string }
variable "pod_cidr"            { type = string; default = "192.168.0.0/16" }
variable "service_cidr"        { type = string; default = "10.0.0.0/16" }
variable "dns_service_ip"      { type = string; default = "10.0.0.10" }
variable "network_plugin"      { type = string; default = "azure" }
variable "network_policy"      { type = string; default = "azure" }
variable "authorized_ip_ranges" { type = list(string); default = [] }
variable "control_plane_identity_id" { type = string }
variable "kubelet_identity" {
  type = object({
    client_id                 = string
    object_id                 = string
    user_assigned_identity_id = string
  })
}
variable "aad_tenant_id"          { type = string }
variable "aad_admin_group_ids"    { type = list(string); default = [] }
variable "azure_rbac_enabled"     { type = bool; default = true }
variable "oidc_issuer_enabled"    { type = bool; default = true }
variable "workload_identity_enabled" { type = bool; default = true }
variable "log_analytics_workspace_id" { type = string }
variable "acr_id"                 { type = string }
variable "tags"                   { type = map(string); default = {} }

variable "system_node_pool" {
  type = object({
    name               = string
    node_count         = number
    min_count          = number
    max_count          = number
    vm_size            = string
    os_disk_size_gb    = number
    os_disk_type       = string
    availability_zones = list(string)
    node_labels        = map(string)
    node_taints        = list(string)
  })
}

variable "user_node_pools" {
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
  default = {}
}
