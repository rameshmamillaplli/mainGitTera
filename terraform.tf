terraform {
  required_providers {
    azurerm = {
      source  = "hashicorp/azurerm"
      version = "5.8.0"
    }
  }
}

provider "azurerm" {
  features {
    resource_group {
      prevent_deletion_if_contains_resources = false
    }
  }

  tenant_id       = "29bebd42-f1ff-4c3d-9688-067e3460dc1f"
  subscription_id = "1111c70d-3fb1-47fe-8e6e-b9cdaa8b050e"
  use_cli         = true
}
