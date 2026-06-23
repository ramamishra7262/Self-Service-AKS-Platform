# ============================================================
# Module: aks
# Provisions a Private AKS cluster with enterprise hardening
# ============================================================

terraform {
  required_providers {
    azurerm = {
      source  = "hashicorp/azurerm"
      version = "~> 3.95"
    }
  }
}

resource "azurerm_kubernetes_cluster" "this" {
  name                = var.cluster_name
  location            = var.location
  resource_group_name = var.resource_group_name
  dns_prefix          = var.cluster_name
  kubernetes_version  = var.kubernetes_version
  sku_tier            = var.sku_tier

  # ─── Private Cluster ─────────────────────────────────────
  private_cluster_enabled             = var.private_cluster
  private_dns_zone_id                 = var.private_dns_zone_id
  private_cluster_public_fqdn_enabled = false

  # ─── Security ────────────────────────────────────────────
  local_account_disabled            = var.local_account_disabled
  role_based_access_control_enabled = true
  azure_policy_enabled              = true
  http_application_routing_enabled  = false
  open_service_mesh_enabled         = false

  # ─── Identity ────────────────────────────────────────────
  identity {
    type         = "UserAssigned"
    identity_ids = [var.control_plane_identity_id]
  }

  kubelet_identity {
    client_id                 = var.kubelet_identity.client_id
    object_id                 = var.kubelet_identity.object_id
    user_assigned_identity_id = var.kubelet_identity.user_assigned_identity_id
  }

  # ─── AAD Integration ─────────────────────────────────────
  azure_active_directory_role_based_access_control {
    managed                = true
    tenant_id              = var.aad_tenant_id
    admin_group_object_ids = var.aad_admin_group_ids
    azure_rbac_enabled     = var.azure_rbac_enabled
  }

  # ─── System Node Pool ────────────────────────────────────
  default_node_pool {
    name                         = var.system_node_pool.name
    node_count                   = var.system_node_pool.node_count
    min_count                    = var.system_node_pool.min_count
    max_count                    = var.system_node_pool.max_count
    vm_size                      = var.system_node_pool.vm_size
    os_disk_size_gb              = var.system_node_pool.os_disk_size_gb
    os_disk_type                 = var.system_node_pool.os_disk_type
    vnet_subnet_id               = var.vnet_subnet_id
    enable_auto_scaling          = true
    enable_host_encryption       = true
    enable_node_public_ip        = false
    only_critical_addons_enabled = true
    zones                        = var.system_node_pool.availability_zones
    node_labels                  = var.system_node_pool.node_labels
    node_taints                  = var.system_node_pool.node_taints

    upgrade_settings {
      max_surge = "33%"
    }
  }

  # ─── Networking ──────────────────────────────────────────
  network_profile {
    network_plugin     = var.network_plugin
    network_policy     = var.network_policy
    pod_cidr           = var.network_plugin == "kubenet" || var.network_plugin == "azure" ? var.pod_cidr : null
    service_cidr       = var.service_cidr
    dns_service_ip     = var.dns_service_ip
    load_balancer_sku  = "standard"
    outbound_type      = "userDefinedRouting"

    load_balancer_profile {
      idle_timeout_in_minutes = 30
    }
  }

  # ─── Workload Identity ───────────────────────────────────
  oidc_issuer_enabled       = var.oidc_issuer_enabled
  workload_identity_enabled = var.workload_identity_enabled

  # ─── Observability ───────────────────────────────────────
  oms_agent {
    log_analytics_workspace_id      = var.log_analytics_workspace_id
    msi_auth_for_monitoring_enabled = true
  }

  # ─── Key Vault Secrets Provider ──────────────────────────
  key_vault_secrets_provider {
    secret_rotation_enabled  = true
    secret_rotation_interval = "2m"
  }

  # ─── Maintenance Window ──────────────────────────────────
  maintenance_window {
    allowed {
      day   = "Sunday"
      hours = [2, 3, 4]
    }
  }

  # ─── Auto Upgrade ────────────────────────────────────────
  automatic_channel_upgrade = "patch"

  # ─── API Server Authorization ────────────────────────────
  api_server_access_profile {
    authorized_ip_ranges = var.authorized_ip_ranges
  }

  # ─── Storage Profile ─────────────────────────────────────
  storage_profile {
    blob_driver_enabled         = true
    disk_driver_enabled         = true
    file_driver_enabled         = true
    snapshot_controller_enabled = true
  }

  lifecycle {
    ignore_changes = [
      # Ignore node count changes (managed by cluster autoscaler)
      default_node_pool[0].node_count,
      # Ignore K8s minor version drift during upgrades
      kubernetes_version,
    ]
    prevent_destroy = false
  }

  tags = var.tags
}

# ─────────────────────────────────────────
# User Node Pools
# ─────────────────────────────────────────

resource "azurerm_kubernetes_cluster_node_pool" "user" {
  for_each = var.user_node_pools

  name                   = each.key
  kubernetes_cluster_id  = azurerm_kubernetes_cluster.this.id
  vm_size                = each.value.vm_size
  node_count             = each.value.node_count
  min_count              = each.value.min_count
  max_count              = each.value.max_count
  enable_auto_scaling    = true
  enable_host_encryption = true
  enable_node_public_ip  = false
  os_disk_size_gb        = each.value.os_disk_size_gb
  os_disk_type           = each.value.os_disk_type
  vnet_subnet_id         = coalesce(each.value.subnet_id, var.vnet_subnet_id)
  zones                  = each.value.availability_zones
  node_labels            = each.value.node_labels
  node_taints            = each.value.node_taints
  mode                   = "User"

  upgrade_settings {
    max_surge = "33%"
  }

  lifecycle {
    ignore_changes = [node_count]
  }

  tags = var.tags
}

# ─────────────────────────────────────────
# ACR Pull Role Assignment
# ─────────────────────────────────────────

resource "azurerm_role_assignment" "acr_pull" {
  scope                = var.acr_id
  role_definition_name = "AcrPull"
  principal_id         = azurerm_kubernetes_cluster.this.kubelet_identity[0].object_id
}

# ─────────────────────────────────────────
# Diagnostic Settings
# ─────────────────────────────────────────

resource "azurerm_monitor_diagnostic_setting" "aks" {
  name                       = "diag-${var.cluster_name}"
  target_resource_id         = azurerm_kubernetes_cluster.this.id
  log_analytics_workspace_id = var.log_analytics_workspace_id

  enabled_log { category = "kube-apiserver" }
  enabled_log { category = "kube-audit" }
  enabled_log { category = "kube-audit-admin" }
  enabled_log { category = "kube-controller-manager" }
  enabled_log { category = "kube-scheduler" }
  enabled_log { category = "cluster-autoscaler" }
  enabled_log { category = "guard" }

  metric {
    category = "AllMetrics"
    enabled  = true
  }
}
