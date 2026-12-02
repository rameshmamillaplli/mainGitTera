resource "azurerm_resource_group" "appgrp" {
  name     = "app-grp"
  location = local.resource_location
}

resource "azurerm_virtual_network" "app_network" {
  name                = local.virtual_network.name
  location            = local.resource_location
  resource_group_name = azurerm_resource_group.appgrp.name
  address_space       = local.virtual_network.address_prefix
}

resource "azurerm_subnet" "app_network_subnets" {
  for_each = var.subnet_information

  name                 = each.key
  resource_group_name  = azurerm_resource_group.appgrp.name
  virtual_network_name = azurerm_virtual_network.app_network.name
  address_prefixes     = [each.value.cidrblock]
}

resource "azurerm_network_security_group" "app_nsg" {
  for_each = var.nsgs_for_subnets

  name                = each.value.nsg_name
  location            = local.resource_location
  resource_group_name = azurerm_resource_group.appgrp.name

  dynamic "security_rule" {
    for_each = var.security_rule
    content {
      name                       = security_rule.value.name
      priority                   = security_rule.value.priority
      direction                  = security_rule.value.direction
      access                     = security_rule.value.access
      protocol                   = security_rule.value.protocol
      source_port_range          = security_rule.value.source_port_range
      destination_port_range     = security_rule.value.destination_port_range
      source_address_prefix      = security_rule.value.source_address_prefix
      destination_address_prefix = security_rule.value.destination_address_prefix
    }
  }
}

resource "azurerm_subnet_network_security_group_association" "app_nsg_assoc" {
  for_each                  = var.nsgs_for_subnets
  subnet_id                 = azurerm_subnet.app_network_subnets[each.value.subnet_name].id
  network_security_group_id = azurerm_network_security_group.app_nsg[each.key].id
}

resource "azurerm_public_ip" "webip" {
  count = var.network_interface_count

  name                = "webip0${count.index + 1}"
  resource_group_name = azurerm_resource_group.appgrp.name
  location            = local.resource_location
  allocation_method   = "Static"
  sku                 = "Standard"
}

resource "azurerm_network_interface" "webinterfaces" {
  count = var.network_interface_count

  name                = "webinterface0${count.index + 1}"
  location            = local.resource_location
  resource_group_name = azurerm_resource_group.appgrp.name

  ip_configuration {
    name                          = var.ip_configure_name
    subnet_id                     = azurerm_subnet.app_network_subnets[local.subnet_order[min(count.index, length(local.subnet_order) - 1)]].id
    private_ip_address_allocation = var.ip_conf_private_ip_address_allocation
    public_ip_address_id          = azurerm_public_ip.webip[count.index].id
  }
}

resource "azurerm_windows_virtual_machine" "webvm" {
  count = var.vmcount

  name                  = "webvm${count.index + 1}"
  resource_group_name   = azurerm_resource_group.appgrp.name
  location              = local.resource_location
  size                  = var.vm_size
  admin_username        = var.admin_username
  admin_password        = var.admin_password
  network_interface_ids = [azurerm_network_interface.webinterfaces[count.index].id]
  #This is comming form the availability set resource which is created in the infrastructure-redundency.tf file
  #availability_set_id = azurerm_availability_set.appset.id
  zone = "3"

  os_disk {
    caching              = "ReadWrite"
    storage_account_type = var.storage_account_type
  }

  source_image_reference {
    publisher = var.image_publisher
    offer     = var.image_offer
    sku       = var.image_sku
    version   = var.image_version
  }
}

resource "azurerm_storage_account" "myappstorageaccount" {
  name                     = "myappstorage753159"
  resource_group_name      = azurerm_resource_group.appgrp.name
  location                 = azurerm_resource_group.appgrp.location
  account_tier             = "Standard"
  account_replication_type = "LRS"

  blob_properties {
    versioning_enabled = var.storage_blob_properties.versioning_enabled
    delete_retention_policy {
      days = var.storage_blob_properties.delete_retention_policy.days
    }
  }
}
resource "azurerm_storage_container" "appcontainer" {
  name                  = "appcontainer"
  storage_account_id    = azurerm_storage_account.myappstorageaccount.id
  container_access_type = "private"
}
resource "azurerm_key_vault" "azurerm_key_vault" {
  name                       = "kv-ci-753159"
  location                   = azurerm_resource_group.appgrp.location
  resource_group_name        = azurerm_resource_group.appgrp.name
  sku_name                   = "standard"
  tenant_id                  = "29bebd42-f1ff-4c3d-9688-067e3460dc1f"
  rbac_authorization_enabled = true
}

resource "azurerm_key_vault_access_policy" "keyvaultpolicy" {
  key_vault_id = azurerm_key_vault.azurerm_key_vault.id
  tenant_id    = "29bebd42-f1ff-4c3d-9688-067e3460dc1f"
  object_id    = "94357e9c-2192-4102-b3b7-9cdb9d614b92" # Replace with the actual object ID of the user or service principal

  key_permissions = [
    "Get",
    "Update",
    "Create",
    "Delete",
    "List",
  ]

  secret_permissions = [
    "Get",
    "List",
    "Set",
    "Delete",
  ]
}

