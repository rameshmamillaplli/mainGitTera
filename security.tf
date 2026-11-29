data "azurerm_client_config" "current" {}

resource "azurerm_key_vault" "app" {
  name                = var.key_vault_name
  location            = azurerm_resource_group.appgrp.location
  resource_group_name = azurerm_resource_group.appgrp.name
  tenant_id           = data.azurerm_client_config.current.tenant_id
  sku_name            = "standard"

  rbac_authorization_enabled    = false
  soft_delete_retention_days    = 7
  purge_protection_enabled      = true
  public_network_access_enabled = false
}
