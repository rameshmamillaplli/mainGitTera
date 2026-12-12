terraform {
  required_providers {
    azurerm = {
      source  = "hashicorp/azurerm"
      version = "5.8.0"
    }
  }

  # Remote state is stored in a separately provisioned Azure Storage account.
  backend "azurerm" {
    use_azuread_auth = true
    use_oidc         = false
  }
}

provider "azurerm" {
  features {
    resource_group {
      prevent_deletion_if_contains_resources = false
    }
  }
  use_oidc = true
}
