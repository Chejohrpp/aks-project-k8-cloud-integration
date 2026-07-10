terraform {
  required_version = ">= 1.6"
  required_providers {
    azurerm = {
      source  = "hashicorp/azurerm"
      version = "~> 4.0"
    }
  }
}

provider "azurerm" {
  features {}

  # Which subscription to deploy into.
  subscription_id = var.subscription_id

  # Credentials come from the service principal via environment variables:
  #   ARM_CLIENT_ID, ARM_CLIENT_SECRET, ARM_TENANT_ID
  # Never hardcode secrets in this file (the repo is public).
}

# Deliverable 03: one resource group that holds everything.
resource "azurerm_resource_group" "rg" {
  name     = var.resource_group_name
  location = var.location
}

# Deliverable 06: the AKS cluster itself.
resource "azurerm_kubernetes_cluster" "aks" {
  name                = var.cluster_name
  location            = azurerm_resource_group.rg.location
  resource_group_name = azurerm_resource_group.rg.name
  dns_prefix          = var.dns_prefix

  # sku_tier defaults to "Free" → the control plane costs nothing.
  # Only the worker nodes (below) and the LoadBalancer's public IP burn credit.

  default_node_pool {
    name       = "system"
    node_count = var.node_count
    vm_size    = var.node_vm_size
  }

  # IMPORTANT: this is the CLUSTER's identity — how AKS itself talks to Azure
  # (to provision the LoadBalancer, disks, etc.). It is a different thing from
  # the service principal Terraform uses to authenticate (deliverable 02).
  # System-assigned managed identity is the modern best practice.
  identity {
    type = "SystemAssigned"
  }

  # Deliverable 05: SSH access into the nodes if something breaks.
  linux_profile {
    admin_username = "azureuser"
    ssh_key {
      key_data = file(pathexpand(var.ssh_public_key_path))
    }
  }

  tags = {
    project = "aks-project"
    course  = "MIICC613"
  }
}
