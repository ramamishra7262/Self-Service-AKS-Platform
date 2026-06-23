# ============================================================
# Self-Service AKS Platform — DEV Environment Root Module
# ============================================================

terraform {
  required_version = ">= 1.7.0"

  required_providers {
    azurerm = {
      source  = "hashicorp/azurerm"
      version = "~> 3.95"
    }
    azuread = {
      source  = "hashicorp/azuread"
      version = "~> 2.47"
    }
    random = {
      source  = "hashicorp/random"
      version = "~> 3.6"
    }
  }
}

provider "azurerm" {
  features {
    key_vault {
      purge_soft_delete_on_destroy    = false
      recover_soft_deleted_key_vaults = true
    }
    resource_group {
      prevent_deletion_if_contains_resources = true
    }
  }
  subscription_id = var.subscription_id
  tenant_id       = var.tenant_id
}

provider "azuread" {
  tenant_id = var.tenant_id
}

# ─────────────────────────────────────────
# Data Sources
# ─────────────────────────────────────────

data "azurerm_client_config" "current" {}

data "azuread_client_config" "current" {}

# ─────────────────────────────────────────
# Resource Groups
# ─────────────────────────────────────────

resource "azurerm_resource_group" "aks" {
  name     = "rg-aks-${var.environment}-${var.location_short}"
  location = var.location
  tags     = local.common_tags
}

resource "azurerm_resource_group" "networking" {
  name     = "rg-networking-${var.environment}-${var.location_short}"
  location = var.location
  tags     = local.common_tags
}

resource "azurerm_resource_group" "shared" {
  name     = "rg-shared-${var.environment}-${var.location_short}"
  location = var.location
  tags     = local.common_tags
}

# ─────────────────────────────────────────
# Log Analytics (deploy first — dependency)
# ─────────────────────────────────────────

module "log_analytics" {
  source = "../../modules/log-analytics"

  name                = "law-${var.environment}-${var.location_short}-001"
  resource_group_name = azurerm_resource_group.shared.name
  location            = var.location
  retention_in_days   = var.log_retention_days
  sku                 = "PerGB2018"
  tags                = local.common_tags
}

# ─────────────────────────────────────────
# Networking
# ─────────────────────────────────────────

module "networking" {
  source = "../../modules/networking"

  vnet_name           = "vnet-${var.environment}-${var.location_short}-001"
  resource_group_name = azurerm_resource_group.networking.name
  location            = var.location
  address_space       = var.vnet_address_space

  subnets = {
    aks_system = {
      name             = "snet-aks-system-${var.environment}"
      address_prefixes = [var.subnet_aks_system_cidr]
      service_endpoints = ["Microsoft.ContainerRegistry", "Microsoft.KeyVault"]
    }
    aks_user = {
      name             = "snet-aks-user-${var.environment}"
      address_prefixes = [var.subnet_aks_user_cidr]
      service_endpoints = ["Microsoft.ContainerRegistry", "Microsoft.KeyVault"]
    }
    private_endpoints = {
      name             = "snet-pe-${var.environment}"
      address_prefixes = [var.subnet_pe_cidr]
      service_endpoints = []
      private_endpoint_network_policies_enabled = true
    }
  }

  private_dns_zones = [
    "privatelink.${var.location}.azmk8s.io",
    "privatelink.azurecr.io",
    "privatelink.vaultcore.azure.net",
    "privatelink.blob.core.windows.net",
  ]

  log_analytics_workspace_id = module.log_analytics.workspace_id
  tags                       = local.common_tags
}

# ─────────────────────────────────────────
# Azure Container Registry
# ─────────────────────────────────────────

module "acr" {
  source = "../../modules/acr"

  name                = "acr${var.environment}${var.location_short}001"
  resource_group_name = azurerm_resource_group.shared.name
  location            = var.location
  sku                 = var.acr_sku

  private_endpoint = {
    subnet_id           = module.networking.subnet_ids["private_endpoints"]
    private_dns_zone_id = module.networking.private_dns_zone_ids["privatelink.azurecr.io"]
  }

  geo_replications = var.acr_geo_replications

  log_analytics_workspace_id = module.log_analytics.workspace_id
  tags                       = local.common_tags
}

# ─────────────────────────────────────────
# Managed Identity
# ─────────────────────────────────────────

module "managed_identity" {
  source = "../../modules/managed-identity"

  environment         = var.environment
  location            = var.location
  resource_group_name = azurerm_resource_group.aks.name
  location_short      = var.location_short

  acr_id       = module.acr.acr_id
  keyvault_ids = [module.keyvault.keyvault_id]
  tags         = local.common_tags
}

# ─────────────────────────────────────────
# Azure Key Vault
# ─────────────────────────────────────────

module "keyvault" {
  source = "../../modules/keyvault"

  name                = "kv-${var.environment}-${var.location_short}-001"
  resource_group_name = azurerm_resource_group.shared.name
  location            = var.location
  tenant_id           = var.tenant_id
  sku_name            = "premium"

  soft_delete_retention_days = 90
  purge_protection_enabled   = true
  enable_rbac_authorization  = true

  private_endpoint = {
    subnet_id           = module.networking.subnet_ids["private_endpoints"]
    private_dns_zone_id = module.networking.private_dns_zone_ids["privatelink.vaultcore.azure.net"]
  }

  # Grant AKS kubelet managed identity access
  role_assignments = [
    {
      principal_id = module.managed_identity.kubelet_identity_principal_id
      role         = "Key Vault Secrets User"
    }
  ]

  log_analytics_workspace_id = module.log_analytics.workspace_id
  tags                       = local.common_tags
}

# ─────────────────────────────────────────
# AKS Cluster
# ─────────────────────────────────────────

module "aks" {
  source = "../../modules/aks"

  cluster_name        = "aks-${var.environment}-${var.location_short}-001"
  resource_group_name = azurerm_resource_group.aks.name
  location            = var.location
  kubernetes_version  = var.kubernetes_version
  sku_tier            = var.aks_sku_tier

  # Network
  vnet_subnet_id         = module.networking.subnet_ids["aks_system"]
  pod_cidr               = var.pod_cidr
  service_cidr           = var.service_cidr
  dns_service_ip         = var.dns_service_ip
  network_plugin         = "azure"
  network_policy         = "azure"
  private_cluster        = true
  private_dns_zone_id    = module.networking.private_dns_zone_ids["privatelink.${var.location}.azmk8s.io"]

  # System node pool
  system_node_pool = {
    name                = "system"
    node_count          = var.system_node_count
    min_count           = var.system_node_min
    max_count           = var.system_node_max
    vm_size             = var.system_node_vm_size
    os_disk_size_gb     = 128
    os_disk_type        = "Ephemeral"
    availability_zones  = var.availability_zones
    node_labels = {
      "node-role" = "system"
    }
    node_taints = ["CriticalAddonsOnly=true:NoSchedule"]
  }

  # User node pools
  user_node_pools = var.user_node_pools

  # Identity
  control_plane_identity_id = module.managed_identity.control_plane_identity_id
  kubelet_identity = {
    client_id                 = module.managed_identity.kubelet_identity_client_id
    object_id                 = module.managed_identity.kubelet_identity_object_id
    user_assigned_identity_id = module.managed_identity.kubelet_identity_id
  }

  # AAD
  aad_tenant_id           = var.tenant_id
  aad_admin_group_ids     = var.aad_admin_group_ids
  azure_rbac_enabled      = true
  local_account_disabled  = true

  # Add-ons
  oidc_issuer_enabled      = true
  workload_identity_enabled = true

  # ACR
  acr_id = module.acr.acr_id

  # Observability
  log_analytics_workspace_id = module.log_analytics.workspace_id

  tags = local.common_tags
}

# ─────────────────────────────────────────
# Storage Account (for ArgoCD artifacts)
# ─────────────────────────────────────────

module "storage" {
  source = "../../modules/storage"

  name                = "st${var.environment}${var.location_short}001"
  resource_group_name = azurerm_resource_group.shared.name
  location            = var.location
  account_tier        = "Standard"
  replication_type    = var.environment == "prod" ? "GRS" : "LRS"

  private_endpoint = {
    subnet_id           = module.networking.subnet_ids["private_endpoints"]
    private_dns_zone_id = module.networking.private_dns_zone_ids["privatelink.blob.core.windows.net"]
  }

  containers = ["argo-artifacts", "terraform-state"]

  tags = local.common_tags
}

# ─────────────────────────────────────────
# Locals
# ─────────────────────────────────────────

locals {
  common_tags = merge(var.tags, {
    environment   = var.environment
    managed_by    = "terraform"
    project       = "self-service-aks-platform"
    last_modified = formatdate("YYYY-MM-DD", timestamp())
  })
}
