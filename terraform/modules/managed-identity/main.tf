# ============================================================
# Module: managed-identity
# Control-plane + Kubelet managed identities + role assignments
# ============================================================

# Control plane identity (used by AKS to manage Azure resources)
resource "azurerm_user_assigned_identity" "control_plane" {
  name                = "mi-aks-cp-${var.environment}-${var.location_short}"
  resource_group_name = var.resource_group_name
  location            = var.location
  tags                = var.tags
}

# Kubelet identity (used by node pools to pull from ACR, read Key Vault)
resource "azurerm_user_assigned_identity" "kubelet" {
  name                = "mi-aks-kubelet-${var.environment}-${var.location_short}"
  resource_group_name = var.resource_group_name
  location            = var.location
  tags                = var.tags
}

# ─────────────────────────────────────────
# Role Assignments — Control Plane
# ─────────────────────────────────────────

# Control plane needs Network Contributor on the VNet subnet
resource "azurerm_role_assignment" "cp_network_contributor" {
  scope                = var.subnet_id != null ? var.subnet_id : "/subscriptions/${data.azurerm_client_config.current.subscription_id}"
  role_definition_name = "Network Contributor"
  principal_id         = azurerm_user_assigned_identity.control_plane.principal_id
}

# Control plane needs Private DNS Zone Contributor for private cluster DNS
resource "azurerm_role_assignment" "cp_private_dns" {
  for_each             = toset(var.keyvault_ids)
  scope                = each.value
  role_definition_name = "Key Vault Secrets User"
  principal_id         = azurerm_user_assigned_identity.control_plane.principal_id
}

# ─────────────────────────────────────────
# Role Assignments — Kubelet
# ─────────────────────────────────────────

resource "azurerm_role_assignment" "kubelet_acr_pull" {
  scope                = var.acr_id
  role_definition_name = "AcrPull"
  principal_id         = azurerm_user_assigned_identity.kubelet.principal_id
}

resource "azurerm_role_assignment" "kubelet_kv_secrets" {
  for_each             = toset(var.keyvault_ids)
  scope                = each.value
  role_definition_name = "Key Vault Secrets User"
  principal_id         = azurerm_user_assigned_identity.kubelet.principal_id
}

resource "azurerm_role_assignment" "kubelet_managed_identity_operator" {
  scope                = "/subscriptions/${data.azurerm_client_config.current.subscription_id}/resourceGroups/${var.resource_group_name}"
  role_definition_name = "Managed Identity Operator"
  principal_id         = azurerm_user_assigned_identity.control_plane.principal_id
}

resource "azurerm_role_assignment" "kubelet_vm_contributor" {
  scope                = "/subscriptions/${data.azurerm_client_config.current.subscription_id}/resourceGroups/${var.resource_group_name}"
  role_definition_name = "Virtual Machine Contributor"
  principal_id         = azurerm_user_assigned_identity.control_plane.principal_id
}

data "azurerm_client_config" "current" {}
