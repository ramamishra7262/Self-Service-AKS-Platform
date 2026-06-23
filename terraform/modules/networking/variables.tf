variable "vnet_name"           { type = string }
variable "resource_group_name" { type = string }
variable "location"            { type = string }
variable "address_space"       { type = list(string) }
variable "private_dns_zones"   { type = list(string); default = [] }
variable "log_analytics_workspace_id" { type = string }
variable "tags"                { type = map(string); default = {} }

variable "subnets" {
  type = map(object({
    name             = string
    address_prefixes = list(string)
    service_endpoints = optional(list(string), [])
    private_endpoint_network_policies_enabled = optional(bool, false)
    delegation = optional(object({
      name = string
      service_delegation = object({
        name    = string
        actions = list(string)
      })
    }))
  }))
}
