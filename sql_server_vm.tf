# SQL Server VM Configuration

# Public IP for SQL Server VM
resource "azurerm_public_ip" "sql_server" {
  name                = "${var.prefix}-sql-server-pip"
  location            = azurerm_resource_group.main.location
  resource_group_name = azurerm_resource_group.main.name
  allocation_method   = "Static"
  sku                 = "Standard"

  tags = var.common_tags
}

# Network Interface for SQL Server VM
resource "azurerm_network_interface" "sql_server" {
  name                = "${var.prefix}-sql-server-nic"
  location            = azurerm_resource_group.main.location
  resource_group_name = azurerm_resource_group.main.name

  ip_configuration {
    name                          = "internal"
    subnet_id                     = azurerm_subnet.database.id
    private_ip_address_allocation = "Dynamic"
    public_ip_address_id          = azurerm_public_ip.sql_server.id
  }

  tags = var.common_tags
}

# Network Security Group for SQL Server
resource "azurerm_network_security_group" "sql_server" {
  name                = "${var.prefix}-sql-server-nsg"
  location            = azurerm_resource_group.main.location
  resource_group_name = azurerm_resource_group.main.name

  security_rule {
    name                       = "RDP"
    priority                   = 1001
    direction                  = "Inbound"
    access                     = "Allow"
    protocol                   = "Tcp"
    source_port_range          = "*"
    destination_port_range     = "3389"
    source_address_prefix      = "*"
    destination_address_prefix = "*"
  }

  security_rule {
    name                       = "SQL-Server"
    priority                   = 1002
    direction                  = "Inbound"
    access                     = "Allow"
    protocol                   = "Tcp"
    source_port_range          = "*"
    destination_port_range     = "1433"
    source_address_prefix      = "*"
    destination_address_prefix = "*"
  }

  security_rule {
    name                       = "SQL-Browser"
    priority                   = 1003
    direction                  = "Inbound"
    access                     = "Allow"
    protocol                   = "Udp"
    source_port_range          = "*"
    destination_port_range     = "1434"
    source_address_prefix      = "*"
    destination_address_prefix = "*"
  }

  security_rule {
    name                       = "WinRM-HTTP"
    priority                   = 1004
    direction                  = "Inbound"
    access                     = "Allow"
    protocol                   = "Tcp"
    source_port_range          = "*"
    destination_port_range     = "5985"
    source_address_prefix      = "*"
    destination_address_prefix = "*"
  }

  security_rule {
    name                       = "WinRM-HTTPS"
    priority                   = 1005
    direction                  = "Inbound"
    access                     = "Allow"
    protocol                   = "Tcp"
    source_port_range          = "*"
    destination_port_range     = "5986"
    source_address_prefix      = "*"
    destination_address_prefix = "*"
  }

  tags = var.common_tags
}

# Associate NSG with SQL Server NIC
resource "azurerm_network_interface_security_group_association" "sql_server" {
  network_interface_id      = azurerm_network_interface.sql_server.id
  network_security_group_id = azurerm_network_security_group.sql_server.id
}

# Data disk for SQL Server data files
resource "azurerm_managed_disk" "sql_data" {
  name                 = "${var.prefix}-sql-data-disk"
  location             = azurerm_resource_group.main.location
  resource_group_name  = azurerm_resource_group.main.name
  storage_account_type = "Premium_LRS"
  create_option        = "Empty"
  disk_size_gb         = var.sql_data_disk_size_gb

  tags = var.common_tags
}

# Log disk for SQL Server log files
resource "azurerm_managed_disk" "sql_log" {
  name                 = "${var.prefix}-sql-log-disk"
  location             = azurerm_resource_group.main.location
  resource_group_name  = azurerm_resource_group.main.name
  storage_account_type = "Premium_LRS"
  create_option        = "Empty"
  disk_size_gb         = var.sql_log_disk_size_gb

  tags = var.common_tags
}

# Windows Virtual Machine with SQL Server
resource "azurerm_windows_virtual_machine" "sql_server" {
  name                = "${var.prefix}-sql-server-vm"
  location            = azurerm_resource_group.main.location
  resource_group_name = azurerm_resource_group.main.name
  size                = var.sql_vm_size
  admin_username      = var.sql_admin_username
  admin_password      = data.azurerm_key_vault_secret.sql_admin_password.value

  network_interface_ids = [
    azurerm_network_interface.sql_server.id,
  ]

  os_disk {
    caching              = "ReadWrite"
    storage_account_type = "Premium_LRS"
  }

  # SQL Server 2022 Developer Edition on Windows Server 2022
  source_image_reference {
    publisher = "MicrosoftSQLServer"
    offer     = "sql2022-ws2022"
    sku       = "sqldev-gen2"
    version   = "latest"
  }

  # Enable automatic updates
  enable_automatic_updates = true
  timezone                 = var.vm_timezone

  tags = var.common_tags
}

# Attach data disk to SQL Server VM
resource "azurerm_virtual_machine_data_disk_attachment" "sql_data" {
  managed_disk_id    = azurerm_managed_disk.sql_data.id
  virtual_machine_id = azurerm_windows_virtual_machine.sql_server.id
  lun                = "0"
  caching            = "ReadOnly"
}

# Attach log disk to SQL Server VM
resource "azurerm_virtual_machine_data_disk_attachment" "sql_log" {
  managed_disk_id    = azurerm_managed_disk.sql_log.id
  virtual_machine_id = azurerm_windows_virtual_machine.sql_server.id
  lun                = "1"
  caching            = "None"
}

# SQL Server Virtual Machine Extension for configuration
resource "azurerm_mssql_virtual_machine" "sql_server" {
  virtual_machine_id               = azurerm_windows_virtual_machine.sql_server.id
  sql_license_type                 = "PAYG"
  r_services_enabled               = false
  sql_connectivity_port            = 1433
  sql_connectivity_type            = "PUBLIC"
  sql_connectivity_update_password = data.azurerm_key_vault_secret.sql_admin_password.value
  sql_connectivity_update_username = var.sql_admin_username

  auto_patching {
    day_of_week                            = "Sunday"
    maintenance_window_duration_in_minutes = 60
    maintenance_window_starting_hour       = 2
  }

  auto_backup {
    retention_period_in_days               = 30
    storage_blob_endpoint                  = azurerm_storage_account.main.primary_blob_endpoint
    storage_account_access_key             = azurerm_storage_account.main.primary_access_key
    system_databases_backup_enabled        = true
  }

  storage_configuration {
    disk_type               = "NEW"
    storage_workload_type   = "GENERAL"
    
    data_settings {
      default_file_path = "F:\\Data"
      luns              = [azurerm_virtual_machine_data_disk_attachment.sql_data.lun]
    }
    
    log_settings {
      default_file_path = "G:\\Log"
      luns              = [azurerm_virtual_machine_data_disk_attachment.sql_log.lun]
    }
  }

  tags = var.common_tags
}
