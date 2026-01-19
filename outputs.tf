# Output values

output "resource_group_name" {
  description = "Name of the resource group"
  value       = azurerm_resource_group.main.name
}

output "virtual_network_name" {
  description = "Name of the virtual network"
  value       = azurerm_virtual_network.main.name
}

output "application_gateway_public_ip" {
  description = "Public IP address of the Application Gateway"
  value       = azurerm_public_ip.appgw.ip_address
}

output "webserver_private_ips" {
  description = "Private IP addresses of the IIS web servers"
  value       = azurerm_network_interface.webserver[*].private_ip_address
}

output "jump_host_public_ip" {
  description = "Public IP address of the jump host"
  value       = azurerm_public_ip.jump_host.ip_address
}

output "jump_host_rdp_info" {
  description = "RDP connection info for the Windows jump host"
  value       = "RDP to: ${azurerm_public_ip.jump_host.ip_address} | Username: ${var.admin_username} | Password: Retrieved from Key Vault secret '${var.vm_admin_password_secret_name}'"
}

output "sql_server_public_ip" {
  description = "Public IP address of the SQL Server VM"
  value       = azurerm_public_ip.sql_server.ip_address
}

output "sql_server_private_ip" {
  description = "Private IP address of the SQL Server VM"
  value       = azurerm_network_interface.sql_server.private_ip_address
}

output "sql_server_vm_name" {
  description = "Name of the SQL Server VM"
  value       = azurerm_windows_virtual_machine.sql_server.name
}

output "sql_server_rdp_info" {
  description = "RDP connection info for the SQL Server VM"
  value       = "RDP to: ${azurerm_public_ip.sql_server.ip_address} | Username: ${var.sql_admin_username} | Password: Retrieved from Key Vault secret '${var.sql_admin_password_secret_name}'"
}

output "sql_server_connection_string" {
  description = "SQL Server connection string"
  value       = "Server=${azurerm_public_ip.sql_server.ip_address},1433;Database=master;User Id=${var.sql_admin_username};Password=<from_key_vault>;Encrypt=True;TrustServerCertificate=True;"
}

output "sql_admin_password" {
  description = "SQL Server admin password (stored in Key Vault)"
  value       = "Password stored in Key Vault secret: ${var.sql_admin_password_secret_name}"
  sensitive   = false
}

output "storage_account_name" {
  description = "Name of the storage account"
  value       = azurerm_storage_account.main.name
}

output "storage_account_primary_access_key" {
  description = "Primary access key for the storage account"
  value       = azurerm_storage_account.main.primary_access_key
  sensitive   = true
}

output "key_vault_name" {
  description = "Name of the Key Vault storing secrets"
  value       = var.use_existing_key_vault ? var.key_vault_name : azurerm_key_vault.main[0].name
}

output "key_vault_uri" {
  description = "URI of the Key Vault"
  value       = local.key_vault_uri
}

output "vm_admin_password_secret_name" {
  description = "Key Vault secret name for VM admin password"
  value       = var.vm_admin_password_secret_name
}

output "sql_admin_password_secret_name" {
  description = "Key Vault secret name for SQL admin password"
  value       = var.sql_admin_password_secret_name
}

output "vm_admin_password" {
  description = "VM admin password (retrieve from Key Vault)"
  value       = "Use: az keyvault secret show --vault-name ${var.use_existing_key_vault ? var.key_vault_name : azurerm_key_vault.main[0].name} --name ${var.vm_admin_password_secret_name} --query value -o tsv"
  sensitive   = false
}

output "aks_namespaces" {
  description = "List of created AKS namespaces"
  value       = [for ns in kubernetes_namespace.departments : ns.metadata[0].name]
}

output "aks_namespace_resource_quotas" {
  description = "Resource quotas for each namespace"
  value = {
    for ns_name, quota in kubernetes_resource_quota.departments : ns_name => {
      cpu_requests    = quota.spec[0].hard["requests.cpu"]
      cpu_limits      = quota.spec[0].hard["limits.cpu"]
      memory_requests = quota.spec[0].hard["requests.memory"]
      memory_limits   = quota.spec[0].hard["limits.memory"]
      max_pods        = quota.spec[0].hard["pods"]
      max_services    = quota.spec[0].hard["services"]
      max_pvcs        = quota.spec[0].hard["persistentvolumeclaims"]
    }
  }
}

output "kubectl_namespace_commands" {
  description = "Useful kubectl commands for namespace management"
  value = {
    list_namespaces = "kubectl get namespaces"
    get_resource_quotas = "kubectl get resourcequota --all-namespaces"
    get_network_policies = "kubectl get networkpolicy --all-namespaces"
    switch_to_tech = "kubectl config set-context --current --namespace=tech"
    switch_to_marketing = "kubectl config set-context --current --namespace=marketing"
    switch_to_accounts = "kubectl config set-context --current --namespace=accounts"
  }
}

output "vpn_gateway_public_ip" {
  description = "Public IP address of the VPN Gateway"
  value       = azurerm_public_ip.vpn_gateway.ip_address
}

output "vpn_gateway_name" {
  description = "Name of the VPN Gateway"
  value       = azurerm_virtual_network_gateway.main.name
}

output "local_network_gateway_name" {
  description = "Name of the Local Network Gateway for AWS"
  value       = azurerm_local_network_gateway.aws.name
}

output "vpn_connection_status" {
  description = "Instructions to check VPN connection status"
  value       = "Use: az network vpn-connection show --name ${azurerm_virtual_network_gateway_connection.aws.name} --resource-group ${azurerm_resource_group.main.name} --query connectionStatus"
}

output "aws_connectivity_info" {
  description = "Information needed for AWS VPN Gateway configuration"
  value = {
    azure_vpn_gateway_ip = azurerm_public_ip.vpn_gateway.ip_address
    azure_vnet_cidr     = azurerm_virtual_network.main.address_space[0]
    connection_name     = azurerm_virtual_network_gateway_connection.aws.name
  }
}

output "storage_file_shares" {
  description = "List of created file shares"
  value = {
    shared_files   = azurerm_storage_share.shared.name
    app_data_share = azurerm_storage_share.app_data.name
    backup_share   = azurerm_storage_share.backups.name
  }
}

output "storage_file_share_urls" {
  description = "URLs for accessing file shares"
  value = {
    shared_files   = "\\\\${azurerm_storage_account.main.name}.file.core.windows.net\\${azurerm_storage_share.shared.name}"
    app_data_share = "\\\\${azurerm_storage_account.main.name}.file.core.windows.net\\${azurerm_storage_share.app_data.name}"
    backup_share   = "\\\\${azurerm_storage_account.main.name}.file.core.windows.net\\${azurerm_storage_share.backups.name}"
  }
}

output "storage_lifecycle_policy" {
  description = "Storage lifecycle management configuration"
  value = {
    delete_after_days = var.storage_lifecycle_delete_after_days
    cool_tier_after_days = var.storage_cool_tier_after_days
    archive_tier_after_days = var.storage_archive_tier_after_days
  }
}

output "storage_mount_commands" {
  description = "Commands to mount file shares on Windows VMs"
  value = {
    powershell_commands = [
      "# Mount shared-files share",
      "net use Z: \\\\${azurerm_storage_account.main.name}.file.core.windows.net\\${azurerm_storage_share.shared.name} /persistent:yes",
      "# Mount app-data share", 
      "net use Y: \\\\${azurerm_storage_account.main.name}.file.core.windows.net\\${azurerm_storage_share.app_data.name} /persistent:yes",
      "# Mount backup share",
      "net use X: \\\\${azurerm_storage_account.main.name}.file.core.windows.net\\${azurerm_storage_share.backups.name} /persistent:yes"
    ]
  }
}

# API Management Outputs
output "api_management_gateway_url" {
  description = "Gateway URL for the API Management service"
  value       = azurerm_api_management.main.gateway_url
}

output "api_management_portal_url" {
  description = "Developer portal URL for the API Management service"
  value       = azurerm_api_management.main.developer_portal_url
}

output "api_management_management_url" {
  description = "Management URL for the API Management service"
  value       = azurerm_api_management.main.management_api_url
}

output "api_management_subscription_key" {
  description = "Primary subscription key for API Management"
  value       = azurerm_api_management_subscription.primary.primary_key
  sensitive   = true
}

output "api_management_subscription_secondary_key" {
  description = "Secondary subscription key for API Management"
  value       = azurerm_api_management_subscription.primary.secondary_key
  sensitive   = true
}

output "api_endpoints" {
  description = "Available API endpoints"
  value = {
    web_services_api = "${azurerm_api_management.main.gateway_url}/api"
    authentication_api = "${azurerm_api_management.main.gateway_url}/auth"
    data_services_api = "${azurerm_api_management.main.gateway_url}/data"
  }
}

output "api_management_info" {
  description = "API Management service information"
  value = {
    name = azurerm_api_management.main.name
    resource_group = azurerm_api_management.main.resource_group_name
    location = azurerm_api_management.main.location
    sku = azurerm_api_management.main.sku_name
    publisher_name = azurerm_api_management.main.publisher_name
    publisher_email = azurerm_api_management.main.publisher_email
  }
}
