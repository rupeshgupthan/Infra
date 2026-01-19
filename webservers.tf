# IIS Web Servers Configuration

# Public IPs for Web Servers
resource "azurerm_public_ip" "webserver1" {
  name                = "${var.prefix}-webserver1-pip"
  location            = azurerm_resource_group.main.location
  resource_group_name = azurerm_resource_group.main.name
  allocation_method   = "Static"
  sku                 = "Standard"

  tags = var.common_tags
}

resource "azurerm_public_ip" "webserver2" {
  name                = "${var.prefix}-webserver2-pip"
  location            = azurerm_resource_group.main.location
  resource_group_name = azurerm_resource_group.main.name
  allocation_method   = "Static"
  sku                 = "Standard"

  tags = var.common_tags
}

# Network Interfaces for Web Servers
resource "azurerm_network_interface" "webserver1" {
  name                = "${var.prefix}-webserver1-nic"
  location            = azurerm_resource_group.main.location
  resource_group_name = azurerm_resource_group.main.name

  ip_configuration {
    name                          = "internal"
    subnet_id                     = azurerm_subnet.webserver.id
    private_ip_address_allocation = "Dynamic"
    public_ip_address_id          = azurerm_public_ip.webserver1.id
  }

  tags = var.common_tags
}

resource "azurerm_network_interface" "webserver2" {
  name                = "${var.prefix}-webserver2-nic"
  location            = azurerm_resource_group.main.location
  resource_group_name = azurerm_resource_group.main.name

  ip_configuration {
    name                          = "internal"
    subnet_id                     = azurerm_subnet.webserver.id
    private_ip_address_allocation = "Dynamic"
    public_ip_address_id          = azurerm_public_ip.webserver2.id
  }

  tags = var.common_tags
}

# Network Security Group for Web Servers
resource "azurerm_network_security_group" "webserver" {
  name                = "${var.prefix}-webserver-nsg"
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
    name                       = "HTTP"
    priority                   = 1002
    direction                  = "Inbound"
    access                     = "Allow"
    protocol                   = "Tcp"
    source_port_range          = "*"
    destination_port_range     = "80"
    source_address_prefix      = "*"
    destination_address_prefix = "*"
  }

  security_rule {
    name                       = "HTTP-8080"
    priority                   = 1003
    direction                  = "Inbound"
    access                     = "Allow"
    protocol                   = "Tcp"
    source_port_range          = "*"
    destination_port_range     = "8080"
    source_address_prefix      = "*"
    destination_address_prefix = "*"
  }

  security_rule {
    name                       = "HTTPS"
    priority                   = 1004
    direction                  = "Inbound"
    access                     = "Allow"
    protocol                   = "Tcp"
    source_port_range          = "*"
    destination_port_range     = "443"
    source_address_prefix      = "*"
    destination_address_prefix = "*"
  }

  security_rule {
    name                       = "WinRM-HTTP"
    priority                   = 1005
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
    priority                   = 1006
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

# Associate NSG with Web Server NICs
resource "azurerm_network_interface_security_group_association" "webserver1" {
  network_interface_id      = azurerm_network_interface.webserver1.id
  network_security_group_id = azurerm_network_security_group.webserver.id
}

resource "azurerm_network_interface_security_group_association" "webserver2" {
  network_interface_id      = azurerm_network_interface.webserver2.id
  network_security_group_id = azurerm_network_security_group.webserver.id
}

# Windows Virtual Machines for Web Servers
resource "azurerm_windows_virtual_machine" "webserver1" {
  name                = "${var.prefix}-webserver1-vm"
  location            = azurerm_resource_group.main.location
  resource_group_name = azurerm_resource_group.main.name
  size                = var.webserver_vm_size
  admin_username      = var.admin_username
  admin_password      = data.azurerm_key_vault_secret.vm_admin_password.value

  network_interface_ids = [
    azurerm_network_interface.webserver1.id,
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

resource "azurerm_windows_virtual_machine" "webserver2" {
  name                = "${var.prefix}-webserver2-vm"
  location            = azurerm_resource_group.main.location
  resource_group_name = azurerm_resource_group.main.name
  size                = var.webserver_vm_size
  admin_username      = var.admin_username
  admin_password      = data.azurerm_key_vault_secret.vm_admin_password.value

  network_interface_ids = [
    azurerm_network_interface.webserver2.id,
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

# PowerShell script to install IIS and configure port 8080
locals {
  iis_install_script = <<-EOT
    # Install IIS and management tools
    Install-WindowsFeature -Name IIS-WebServerRole -IncludeManagementTools
    Install-WindowsFeature -Name IIS-WebServer
    Install-WindowsFeature -Name IIS-CommonHttpFeatures
    Install-WindowsFeature -Name IIS-HttpErrors
    Install-WindowsFeature -Name IIS-HttpLogging
    Install-WindowsFeature -Name IIS-HttpRedirect
    Install-WindowsFeature -Name IIS-ApplicationDevelopment
    Install-WindowsFeature -Name IIS-NetFxExtensibility45
    Install-WindowsFeature -Name IIS-HealthAndDiagnostics
    Install-WindowsFeature -Name IIS-HttpCompressionStatic
    Install-WindowsFeature -Name IIS-Security
    Install-WindowsFeature -Name IIS-RequestFiltering
    Install-WindowsFeature -Name IIS-StaticContent
    Install-WindowsFeature -Name IIS-DefaultDocument
    Install-WindowsFeature -Name IIS-DirectoryBrowsing
    Install-WindowsFeature -Name IIS-ASPNET45

    # Import WebAdministration module
    Import-Module WebAdministration

    # Create a new site on port 8080
    New-WebSite -Name "DefaultAppPool8080" -Port 8080 -PhysicalPath "C:\inetpub\wwwroot"
    
    # Remove default website to avoid conflicts
    Remove-WebSite -Name "Default Web Site"
    
    # Create a custom index.html page
    $hostname = $env:COMPUTERNAME
    $indexContent = @"
<!DOCTYPE html>
<html>
<head>
    <title>Web Server - $hostname</title>
    <style>
        body { font-family: Arial, sans-serif; margin: 40px; background-color: #f5f5f5; }
        .container { background-color: white; padding: 30px; border-radius: 10px; box-shadow: 0 2px 10px rgba(0,0,0,0.1); }
        h1 { color: #2c3e50; text-align: center; }
        .info { background-color: #ecf0f1; padding: 20px; border-radius: 5px; margin: 20px 0; }
        .server-name { color: #e74c3c; font-weight: bold; }
    </style>
</head>
<body>
    <div class="container">
        <h1>Welcome to IIS Web Server</h1>
        <div class="info">
            <h3>Server Information</h3>
            <p><strong>Server Name:</strong> <span class="server-name">$hostname</span></p>
            <p><strong>Port:</strong> 8080</p>
            <p><strong>Date/Time:</strong> $(Get-Date)</p>
            <p><strong>IIS Version:</strong> 10.0</p>
        </div>
        <div class="info">
            <h3>Application Gateway Integration</h3>
            <p>This server is configured to work with Azure Application Gateway</p>
            <p>Backend pool routing is configured for load balancing</p>
        </div>
    </div>
</body>
</html>
"@
    
    $indexContent | Out-File -FilePath "C:\inetpub\wwwroot\index.html" -Encoding UTF8
    
    # Configure firewall rules
    New-NetFirewallRule -DisplayName "Allow HTTP 8080" -Direction Inbound -Protocol TCP -LocalPort 8080 -Action Allow
    New-NetFirewallRule -DisplayName "Allow HTTP 80" -Direction Inbound -Protocol TCP -LocalPort 80 -Action Allow
    
    # Start the website
    Start-WebSite -Name "DefaultAppPool8080"
    
    # Ensure IIS service is running
    Start-Service W3SVC
    Set-Service W3SVC -StartupType Automatic
  EOT
}

# Virtual Machine Extensions to install and configure IIS
resource "azurerm_virtual_machine_extension" "webserver1_iis" {
  name                 = "install-iis"
  virtual_machine_id   = azurerm_windows_virtual_machine.webserver1.id
  publisher            = "Microsoft.Compute"
  type                 = "CustomScriptExtension"
  type_handler_version = "1.10"

  settings = jsonencode({
    commandToExecute = "powershell -ExecutionPolicy Unrestricted -Command \"${local.iis_install_script}\""
  })

  tags = var.common_tags
}

resource "azurerm_virtual_machine_extension" "webserver2_iis" {
  name                 = "install-iis"
  virtual_machine_id   = azurerm_windows_virtual_machine.webserver2.id
  publisher            = "Microsoft.Compute"
  type                 = "CustomScriptExtension"
  type_handler_version = "1.10"

  settings = jsonencode({
    commandToExecute = "powershell -ExecutionPolicy Unrestricted -Command \"${local.iis_install_script}\""
  })

  tags = var.common_tags
}
