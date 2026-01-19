# Jump Host Virtual Machine Configuration

# Public IP for Jump Host
resource "azurerm_public_ip" "jump_host" {
  name                = "${var.prefix}-jumphost-pip"
  location            = azurerm_resource_group.main.location
  resource_group_name = azurerm_resource_group.main.name
  allocation_method   = "Static"
  sku                 = "Standard"

  tags = var.common_tags
}

# Network Interface for Jump Host
resource "azurerm_network_interface" "jump_host" {
  name                = "${var.prefix}-jumphost-nic"
  location            = azurerm_resource_group.main.location
  resource_group_name = azurerm_resource_group.main.name

  ip_configuration {
    name                          = "internal"
    subnet_id                     = azurerm_subnet.jump_host.id
    private_ip_address_allocation = "Dynamic"
    public_ip_address_id          = azurerm_public_ip.jump_host.id
  }

  tags = var.common_tags
}

# Windows Virtual Machine (Jump Host)
resource "azurerm_windows_virtual_machine" "jump_host" {
  name                = "${var.prefix}-jumphost-vm"
  location            = azurerm_resource_group.main.location
  resource_group_name = azurerm_resource_group.main.name
  size                = var.jump_host_size
  admin_username      = var.admin_username
  admin_password      = data.azurerm_key_vault_secret.vm_admin_password.value

  network_interface_ids = [
    azurerm_network_interface.jump_host.id,
  ]

  os_disk {
    caching              = "ReadWrite"
    storage_account_type = "Premium_LRS"
  }

  source_image_reference {
    publisher = "MicrosoftWindowsServer"
    offer     = "WindowsServer"
    sku       = "2022-datacenter-g2"
    version   = "latest"
  }

  # Enable automatic updates
  enable_automatic_updates = true
  timezone                 = var.vm_timezone

  tags = var.common_tags
}
