output "control_plane_identity_id"        { value = azurerm_user_assigned_identity.control_plane.id }
output "control_plane_identity_principal_id" { value = azurerm_user_assigned_identity.control_plane.principal_id }
output "kubelet_identity_id"              { value = azurerm_user_assigned_identity.kubelet.id }
output "kubelet_identity_client_id"       { value = azurerm_user_assigned_identity.kubelet.client_id }
output "kubelet_identity_object_id"       { value = azurerm_user_assigned_identity.kubelet.principal_id }
output "kubelet_identity_principal_id"    { value = azurerm_user_assigned_identity.kubelet.principal_id }
