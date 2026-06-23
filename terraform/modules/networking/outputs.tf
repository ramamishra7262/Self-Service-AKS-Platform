output "vnet_id"   { value = azurerm_virtual_network.this.id }
output "vnet_name" { value = azurerm_virtual_network.this.name }

output "subnet_ids" {
  value = { for k, v in azurerm_subnet.this : k => v.id }
}

output "private_dns_zone_ids" {
  value = { for k, v in azurerm_private_dns_zone.this : k => v.id }
}

output "route_table_id" { value = azurerm_route_table.aks.id }
