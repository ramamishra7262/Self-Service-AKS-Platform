variable "environment"          { type = string }
variable "location"             { type = string }
variable "location_short"       { type = string }
variable "resource_group_name"  { type = string }
variable "acr_id"               { type = string }
variable "keyvault_ids"         { type = list(string); default = [] }
variable "subnet_id"            { type = string; default = null }
variable "tags"                 { type = map(string); default = {} }
