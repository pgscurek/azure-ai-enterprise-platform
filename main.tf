# 1. Tell Terraform to use the Microsoft Azure Provider
terraform {
  required_providers {
    azurerm = {
      source = "hashicorp/azurerm"
      version = "~> 3.0"
    }
  }
}

provider "azurerm" {
  features {} # Required configuration block for the Azure provider
}

# 2. Define the Administrative Box (Resource Group)
resource "azurerm_resource_group" "capstone_rg" {
  name     = "rg-enterprise-ai-platform"
  location = "East US" # You can change this to your preferred Azure region
}

# 3. The Network Perimeter (Virtual Network)
resource "azurerm_virtual_network" "capstone_vnet" {
  name                = "vnet-enterprise-core"
  location            = azurerm_resource_group.capstone_rg.location
  resource_group_name = azurerm_resource_group.capstone_rg.name
  address_space       = ["10.0.0.0/16"] # Gives us 65,536 private IPs to work with
}

# 4. The Compute Subnet (For AKS Cluster)
resource "azurerm_subnet" "compute_subnet" {
  name                 = "snet-compute"
  resource_group_name  = azurerm_resource_group.capstone_rg.name
  virtual_network_name = azurerm_virtual_network.capstone_vnet.name
  address_prefixes     = ["10.0.1.0/24"] # Fives us 256 IPs for our servers
}

# 5. The Isolated Data Subnet (For Vector Database)
resource "azurerm_subnet" "data_subnet" {
  name                 = "snet-data"
  resource_group_name  = azurerm_resource_group.capstone_rg.name
  virtual_network_name = azurerm_virtual_network.capstone_vnet.name
  address_prefixes     = ["10.0.2.0/24"] # Gives us 256 IPs isolated for data storage
}

# 6. The Enterprise Container Platform (AKS Cluster)
resource "azurerm_kubernetes_cluster" "capstone_aks" {
  name                = "aks-enterprise-ai"
  location            = azurerm_resource_group.capstone_rg.location
  resource_group_name = azurerm_resource_group.capstone_rg.name
  dns_prefix          = "enterprise-ai-cluster"

  # Enforce standard Kubernetes RBAC security mapping
  local_account_disabled = false

  # Define the default Linux worker node pool
  default_node_pool {
    name       = "default"
    node_count = 1
    #    vm_size    = "Standard_D4as_v5" # 4 vCPUs, 16GB RAM (needed to host local LLMs comfortably later)
    vm_size    = "Standard_B4ms" # Burstable family (4 cvpus, 16GB RAM)
    # B-series credits accumulate during idle times, making it perfect and cheap for labs.

    # Crucial: Link this cluster node pool directly to your compute subnet
    vnet_subnet_id = azurerm_subnet.compute_subnet.id
  }

  # Use Managed Identity for Azure control plane interactions instead of legacy Service Principals
  identity {
    type = "SystemAssigned"
  }

# Configure advanced Azure CNI networking and define internal service ranges
  network_profile {
    network_plugin     = "azure"
    load_balancer_sku  = "standard"
    
    # New Explicit Blocks:
    service_cidr       = "10.240.0.0/16" # Internal K8s service routing (No overlap with 10.0.0.0/16)
    dns_service_ip     = "10.240.0.10"   # CoreDNS IP inside the service range (Must end in .10 per Azure standard)
  }
}
