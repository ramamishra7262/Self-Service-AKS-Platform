variable "name"                { type = string }
variable "resource_group_name" { type = string }
variable "location"            { type = string }
variable "tenant_id"           { type = string }
variable "sku_name"            { type = string; default = "premium" }
variable "soft_delete_retention_days" { type = number; default = 90 }
variable "purge_protection_enabled"  { type = bool; default = true }
variable "enable_rbac_authorization" { type = bool; default = true }
variable "log_analytics_workspace_id" { type = string }
variable "tags"                { type = map(string); default = {} }

variable "private_endpoint" {
  type = object({
    subnet_id           = string
    private_dns_zone_id = string
  })
}

variable "role_assignments" {
  type = list(object({
    principal_id = string
    role         = string
  }))
  default = []
}
