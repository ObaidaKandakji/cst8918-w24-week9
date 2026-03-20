terraform {
  required_version = ">= 1.14.0"

  required_providers {
    azurerm = {
      source  = "hashicorp/azurerm"
      version = "~> 4.0"
    }

    random = {
      source  = "hashicorp/random"
      version = "~> 3.0"
    }

    tls = {
      source  = "hashicorp/tls"
      version = "~> 4.0"
    }
  }
}

provider "azurerm" {
  features {}
}

resource "random_pet" "resource_group" {
  prefix = "cst8918-h09-rg"
}

resource "random_pet" "cluster" {
  prefix = "cst8918-h09-aks"
}

resource "random_pet" "dns" {
  prefix = "cst8918-h09-dns"
}

resource "tls_private_key" "ssh" {
  algorithm = "RSA"
  rsa_bits  = 4096
}

resource "azurerm_resource_group" "this" {
  name     = random_pet.resource_group.id
  location = var.location
}

data "azurerm_kubernetes_service_versions" "current" {
  location        = azurerm_resource_group.this.location
  include_preview = false
}

resource "azurerm_kubernetes_cluster" "app" {
  name                = random_pet.cluster.id
  location            = azurerm_resource_group.this.location
  resource_group_name = azurerm_resource_group.this.name
  dns_prefix          = random_pet.dns.id
  kubernetes_version  = data.azurerm_kubernetes_service_versions.current.latest_version

  identity {
    type = "SystemAssigned"
  }

  default_node_pool {
    name                 = "system"
    vm_size              = "Standard_B2s"
    type                 = "VirtualMachineScaleSets"
    auto_scaling_enabled = true
    min_count            = 1
    max_count            = 3
  }

  linux_profile {
    admin_username = "azureuser"

    ssh_key {
      key_data = tls_private_key.ssh.public_key_openssh
    }
  }

  network_profile {
    network_plugin    = "azure"
    load_balancer_sku = "standard"
  }
}
