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
