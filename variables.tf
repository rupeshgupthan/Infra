# Variables for Azure Terraform Configuration

variable "resource_group_name" {
  description = "Name of the resource group"
  type        = string
  default     = "rg-terraform-demo"
}

variable "location" {
  description = "Azure region for resources"
  type        = string
  default     = "West Europe"
}

variable "prefix" {
  description = "Prefix for resource names"
  type        = string
  default     = "terraform-demo"
}

variable "aks_node_count" {
  description = "Number of nodes in the AKS cluster"
  type        = number
  default     = 2
}

variable "aks_node_size" {
  description = "Size of the AKS nodes"
  type        = string
  default     = "Standard_D2s_v3"
}

variable "jump_host_size" {
  description = "Size of the jump host VM"
  type        = string
  default     = "Standard_B2s"
}

variable "admin_username" {
  description = "Admin username for VMs"
  type        = string
  default     = "azureuser"
}

variable "sql_admin_username" {
  description = "SQL Server admin username"
  type        = string
  default     = "sqladmin"
}

variable "common_tags" {
  description = "Common tags for all resources"
  type        = map(string)
  default = {
    Environment = "Development"
    Project     = "Terraform-Demo"
    ManagedBy   = "Terraform"
  }
}

variable "key_vault_name" {
  description = "Name of the Azure Key Vault to store/retrieve secrets"
  type        = string
  default     = ""
}

variable "key_vault_resource_group" {
  description = "Resource group name where the Key Vault exists"
  type        = string
  default     = ""
}

variable "use_existing_key_vault" {
  description = "Whether to use an existing Key Vault (true) or create a new one (false)"
  type        = bool
  default     = false
}

variable "vm_admin_password_secret_name" {
  description = "Name of the secret in Key Vault for VM admin password"
  type        = string
  default     = "vm-admin-password"
}

variable "sql_admin_password_secret_name" {
  description = "Name of the secret in Key Vault for SQL admin password"
  type        = string
  default     = "sql-admin-password"
}

# AKS Namespace Configuration
variable "department_namespaces" {
  description = "List of department namespaces to create in AKS"
  type = list(object({
    name        = string
    description = string
    cpu_request = string
    cpu_limit   = string
    memory_request = string
    memory_limit = string
    max_pods    = number
    max_services = number
    max_pvcs    = number
  }))
  default = [
    {
      name           = "tech"
      description    = "Namespace for Technology department applications"
      cpu_request    = "4"
      cpu_limit      = "8"
      memory_request = "8Gi"
      memory_limit   = "16Gi"
      max_pods       = 20
      max_services   = 10
      max_pvcs       = 5
    },
    {
      name           = "marketing"
      description    = "Namespace for Marketing department applications"
      cpu_request    = "2"
      cpu_limit      = "4"
      memory_request = "4Gi"
      memory_limit   = "8Gi"
      max_pods       = 10
      max_services   = 5
      max_pvcs       = 3
    },
    {
      name           = "accounts"
      description    = "Namespace for Accounts department applications"
      cpu_request    = "2"
      cpu_limit      = "4"
      memory_request = "4Gi"
      memory_limit   = "8Gi"
      max_pods       = 10
      max_services   = 5
      max_pvcs       = 3
    }
  ]
}

variable "enable_namespace_isolation" {
  description = "Enable network policies for namespace isolation"
  type        = bool
  default     = true
}

# SQL Server VM Configuration
variable "sql_vm_size" {
  description = "Size of the SQL Server VM"
  type        = string
  default     = "Standard_D4s_v3"
}

variable "sql_data_disk_size_gb" {
  description = "Size of the SQL Server data disk in GB"
  type        = number
  default     = 128
}

variable "sql_log_disk_size_gb" {
  description = "Size of the SQL Server log disk in GB"
  type        = number
  default     = 64
}

# Web Server VM Configuration
variable "webserver_vm_size" {
  description = "Size of the web server VMs"
  type        = string
  default     = "Standard_B2s"
}

# VPN Gateway Configuration
variable "enable_bgp" {
  description = "Enable BGP for VPN Gateway"
  type        = bool
  default     = false
}

variable "vpn_gateway_sku" {
  description = "SKU for VPN Gateway"
  type        = string
  default     = "VpnGw1"
  validation {
    condition     = contains(["Basic", "VpnGw1", "VpnGw2", "VpnGw3", "VpnGw4", "VpnGw5"], var.vpn_gateway_sku)
    error_message = "VPN Gateway SKU must be one of: Basic, VpnGw1, VpnGw2, VpnGw3, VpnGw4, VpnGw5."
  }
}

variable "aws_vpn_gateway_ip" {
  description = "Public IP address of AWS VPN Gateway"
  type        = string
  default     = ""
}

variable "aws_vpc_cidr_blocks" {
  description = "CIDR blocks of AWS VPC that will connect to Azure"
  type        = list(string)
  default     = ["172.16.0.0/16"]
}

variable "vpn_shared_key" {
  description = "Shared key for VPN connection (must match AWS side)"
  type        = string
  default     = ""
  sensitive   = true
}

variable "vm_timezone" {
  description = "Timezone for Windows VMs (West Europe timezone by default)"
  type        = string
  default     = "W. Europe Standard Time"
}

# Storage Account Configuration
variable "storage_lifecycle_delete_after_days" {
  description = "Number of days after which blobs should be automatically deleted"
  type        = number
  default     = 30
}

variable "storage_cool_tier_after_days" {
  description = "Number of days after which blobs should be moved to cool tier"
  type        = number
  default     = 7
}

variable "storage_archive_tier_after_days" {
  description = "Number of days after which blobs should be moved to archive tier"
  type        = number
  default     = 15
}

variable "file_share_quota_gb" {
  description = "Default quota for file shares in GB"
  type        = number
  default     = 100
}

# API Management Variables
variable "api_management_publisher_name" {
  description = "The name of the publisher/organization for API Management"
  type        = string
  default     = "Terraform Demo Organization"
}

variable "api_management_publisher_email" {
  description = "The email of the publisher/organization for API Management"
  type        = string
  default     = "admin@terraform-demo.com"
}

variable "api_management_sku_name" {
  description = "The pricing tier of this API Management service"
  type        = string
  default     = "Developer_1"
  validation {
    condition = contains([
      "Developer_1", "Basic_1", "Basic_2", "Standard_1", "Standard_2", 
      "Premium_1", "Premium_2", "Premium_4", "Premium_8", "Premium_12"
    ], var.api_management_sku_name)
    error_message = "The API Management SKU must be a valid Azure API Management pricing tier."
  }
}
