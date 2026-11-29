
variable "vm_name" {
  type        = string
  description = "This is the name for the virtual machine."
  default     = "webvm01"
}

variable "vm_size" {
  type        = string
  description = "This is the size of the machine."
  default     = "Standard_B2ats_v2"
}

variable "admin_username" {
  type        = string
  description = "This is the admin user name for the virtual machine."
  default     = "azureuser"
}

variable "admin_password" {
  type        = string
  description = "This is the admin password for the virtual machine."
  sensitive   = true
  default     = "P@ssw0rd1234!"
}

variable "key_vault_name" {
  type        = string
  description = "Globally unique 3-24 character name for the Azure Key Vault."

  validation {
    condition     = can(regex("^[A-Za-z][A-Za-z0-9]{1}[A-Za-z0-9-]{0,21}[A-Za-z0-9]$", var.key_vault_name)) && !strcontains(var.key_vault_name, "--")
    error_message = "key_vault_name must be 3-24 characters, start with a letter, end with a letter or number, and contain no consecutive hyphens."
  }
}

variable "storage_account_type" {
  type        = string
  description = "This is the OS disk storage type."
  default     = "Standard_LRS"
}

variable "network_interface_count" {
  type        = number
  description = "This is the count of network interfaces to be created."
  default     = 3

  validation {
    condition     = var.network_interface_count >= 1 && var.network_interface_count <= 3 && floor(var.network_interface_count) == var.network_interface_count
    error_message = "network_interface_count must be a whole number between 1 and 3 for the configured VM size."
  }
}
variable "vmcount" {
  type        = number
  description = "This is the count of virtual machines to be created."
  default     = 3

  validation {
    condition     = var.vmcount >= 1 && var.vmcount <= 3 && floor(var.vmcount) == var.vmcount
    error_message = "vmcount must be a whole number between 1 and 3 for the configured VM size."
  }
}

variable "subnet_information" {
  type = map(object({
    cidrblock = string
  }))

  default = {
    websubnet01 = { cidrblock = "10.0.0.0/24" }
    appsubnet01 = { cidrblock = "10.0.1.0/24" }
  }
}
variable "image_publisher" {
  type        = string
  description = "This is the image publisher for the virtual machine."
  default     = "MicrosoftWindowsServer"
}
variable "image_offer" {
  type        = string
  description = "This is the image offer for the virtual machine."
  default     = "WindowsServer"
}
variable "image_sku" {
  type        = string
  description = "This is the image sku for the virtual machine."
  default     = "2022-DataCenter"
}
variable "image_version" {
  type        = string
  description = "This is the image version for the virtual machine."
  default     = "latest"
}
variable "ip_configure_name" {
  type        = string
  description = "This is the ip configuration for the virtual machine."
  default     = "internal"
}
variable "ip_conf_private_ip_address_allocation" {
  type        = string
  description = "This is the ip configuration private ip allocation for the virtual machine."
}
variable "nsgs_for_subnets" {
  type = map(object({
    nsg_name    = string
    subnet_name = string
  }))
}
variable "security_rule" {
  type = map(object({
    name                       = string
    priority                   = number
    direction                  = string
    access                     = string
    protocol                   = string
    source_port_range          = string
    destination_port_range     = string
    source_address_prefix      = string
    destination_address_prefix = string
  }))
}
variable "storage_blob_properties" {
  type = object({
    versioning_enabled = bool
  delete_retention_policy = object({ days = number }) })
}