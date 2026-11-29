locals {
  resource_location = "centralindia"
  virtual_network = {
    name           = "app-network"
    address_prefix = ["10.0.0.0/16"]
  }

  subnet_order = ["websubnet01", "appsubnet01"]
}

