variable "subscription_id" {
  description = "Azure subscription ID (az account show --query id -o tsv)."
  type        = string
}

variable "resource_group_name" {
  description = "Name of the resource group Terraform will create."
  type        = string
  default     = "rg-aks-project"
}

variable "location" {
  description = "Azure region. Closest to Guatemala: eastus2 / southcentralus / mexicocentral."
  type        = string
  default     = "eastus2"
}

variable "cluster_name" {
  description = "AKS cluster name."
  type        = string
  default     = "aks-devops-junction"
}

variable "dns_prefix" {
  description = "DNS prefix for the cluster's API server."
  type        = string
  default     = "aksdevops"
}

variable "node_count" {
  description = "Worker nodes. Keep at 1 to save credit; nginx + LoadBalancer fit fine."
  type        = number
  default     = 1
}

variable "node_vm_size" {
  description = "Cheapest SKU meeting AKS minimums. If your region rejects it, use Standard_DS2_v2."
  type        = string
  default     = "Standard_B2s"
}

variable "ssh_public_key_path" {
  description = "Path to your SSH public key (created with ssh-keygen)."
  type        = string
  default     = "~/.ssh/aks_rsa.pub"
}
