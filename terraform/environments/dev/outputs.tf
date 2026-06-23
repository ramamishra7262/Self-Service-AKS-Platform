# ============================================================
# DEV Environment Outputs
# ============================================================

output "aks_cluster_name" {
  description = "AKS cluster name"
  value       = module.aks.cluster_name
}

output "aks_cluster_id" {
  description = "AKS cluster resource ID"
  value       = module.aks.cluster_id
}

output "aks_oidc_issuer_url" {
  description = "OIDC issuer URL for Workload Identity federation"
  value       = module.aks.oidc_issuer_url
}

output "acr_login_server" {
  description = "ACR login server FQDN"
  value       = module.acr.login_server
}

output "keyvault_uri" {
  description = "Key Vault URI"
  value       = module.keyvault.vault_uri
}

output "keyvault_name" {
  description = "Key Vault name"
  value       = module.keyvault.keyvault_name
}

output "log_analytics_workspace_id" {
  description = "Log Analytics Workspace ID"
  value       = module.log_analytics.workspace_id
}

output "vnet_id" {
  description = "Virtual Network ID"
  value       = module.networking.vnet_id
}

output "kubelet_identity_client_id" {
  description = "Kubelet managed identity client ID (used for Workload Identity)"
  value       = module.managed_identity.kubelet_identity_client_id
}

output "resource_group_aks" {
  description = "AKS resource group name"
  value       = azurerm_resource_group.aks.name
}
