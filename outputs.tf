output "resource_group" {
  description = "The resource group that was created."
  value       = azurerm_resource_group.rg.name
}

output "cluster_name" {
  description = "The AKS cluster name."
  value       = azurerm_kubernetes_cluster.aks.name
}

# Deliverable 06 asks for the kube_admin_config output specifically.
# Gotcha: Azure only populates kube_admin_config_raw when AAD RBAC is enabled
# on the cluster — this cluster doesn't use AAD, so that attribute is an empty
# string. coalesce() falls back to kube_config_raw, which for a non-AAD cluster
# with local accounts IS the admin (cluster-admin) kubeconfig.
output "kube_admin_config_raw" {
  description = "Admin kubeconfig (raw). Use: terraform output -raw kube_admin_config_raw > kubeconfig.yaml"
  value = coalesce(
    azurerm_kubernetes_cluster.aks.kube_admin_config_raw,
    azurerm_kubernetes_cluster.aks.kube_config_raw
  )
  sensitive = true
}

output "kube_config_raw" {
  description = "User kubeconfig (raw)."
  value       = azurerm_kubernetes_cluster.aks.kube_config_raw
  sensitive   = true
}
