# Azure Infrastructure with Terraform

This Terraform configuration creates a comprehensive Azure infrastructure including:

```
Internet                           AWS VPC (172.16.0.0/16)
    |                                     |
Application Gateway                   VPN Gateway (AWS)
    |                                     |
Virtual Network (10.0.0.0/8)  <--VPN--> VPN Gateway (Azure)
    ├── Webserver Subnet (10.0.1.0/24)
    ├── App Gateway Subnet (10.0.2.0/24)  
    ├── Jump Host Subnet (10.0.3.0/24)
    ├── Database Subnet (10.0.4.0/24)
    ├── API Management Subnet (10.0.5.0/24)
    └── Gateway Subnet (10.0.255.0/27)
```

## Infrastructure Components

- **Virtual Network (VNet)** with multiple subnets including gateway subnet
- **VPN Gateway** for site-to-site connectivity with AWS
- **Application Gateway** for load balancing and web application firewall
- **API Management** for centralized API gateway and management
- **IIS Web Servers** (2 VMs) for application hosting and API processing
- **Jump Host VM** (Windows Server 2022) for secure access to internal resources
- **SQL Server VM** (Windows Server 2022 + SQL Server 2022) with dedicated data and log disks
- **Storage Account** with multiple containers, file shares, and automated lifecycle management
- **Azure Key Vault** for secure password and secrets management

## Prerequisites

1. **Azure CLI** installed and configured
2. **Terraform** installed (version >= 1.0)
3. **Azure subscription** with appropriate permissions in West Europe region

## Quick Start

### Regional Deployment
This configuration deploys all resources to **West Europe** region by default, which offers:
- 🌍 **GDPR Compliance** - EU data residency requirements
- 🌍 **Low Latency** - Optimal performance for European users
- 🌍 **High Availability** - Multiple availability zones in West Europe
- 🌍 **Cost Optimization** - Competitive pricing for European deployments

### Deployment Steps

1. **Clone and navigate to the directory:**
   ```bash
   cd terraform
   ```

2. **Copy and customize variables:**
   ```bash
   cp terraform.tfvars.example terraform.tfvars
   # Edit terraform.tfvars with your preferred values
   ```

3. **Initialize Terraform:**
   ```bash
   terraform init
   ```

4. **Plan the deployment:**
   ```bash
   terraform plan
   ```

5. **Apply the configuration:**
   ```bash
   terraform apply
   ```

## Configuration Files

- **`main.tf`** - Main resource definitions including VNet, subnets, and NSGs
- **`variables.tf`** - Variable definitions with defaults
- **`outputs.tf`** - Output values for important resource information
- **`application_gateway.tf`** - Application Gateway configuration
- **`webservers.tf`** - IIS web servers configuration
- **`api_management.tf`** - API Management Gateway configuration
- **`jump_host.tf`** - Jump host virtual machine configuration
- **`sql_server_vm.tf`** - SQL Server VM configuration with dedicated disks and auto-backup
- **`vpn_gateway.tf`** - VPN Gateway configuration for AWS connectivity
- **`storage.tf`** - Storage account and containers configuration
- **`key_vault.tf`** - Azure Key Vault configuration for secure password management

## Architecture Overview

```
Internet
    |
Application Gateway (Public IP)
    |
API Management Gateway
    |
Virtual Network (10.0.0.0/8)
    ├── IIS Web Servers Subnet (10.0.1.0/24)
    ├── App Gateway Subnet (10.0.2.0/24)
    ├── Jump Host Subnet (10.0.3.0/24)
    ├── Database Subnet (10.0.4.0/24)
    ├── API Management Subnet (10.0.5.0/24)
    └── Gateway Subnet (10.0.255.0/27)
```

## Key Features

### Security
- Network Security Groups (NSGs) for traffic control
- Site-to-site VPN with IPsec encryption for AWS connectivity
- Private endpoints for database access
- Password-based authentication for Windows jump host
- Azure Key Vault for secure password and secrets management
- HTTPS-only storage account access

### High Availability
- Multiple availability zones support
- Load balancer integration
- Backup and retention policies

### Monitoring
- Integrated monitoring and logging for API Management
- Application Gateway metrics and diagnostics

### VPN Gateway
- **VPN Gateway** for secure site-to-site connectivity with AWS

## Important Outputs

After successful deployment, you'll get:

- **Application Gateway Public IP** - Access point for your applications
- **Jump Host RDP Info** - RDP connection details for Windows jump host
- **API Management Gateway URL** - API Gateway endpoints for application access
- **SQL Server Details** - VM connection information and database access
- **Storage Account Information** - Account name and access keys

## Post-Deployment Steps

### 1. Access API Management Gateway
```bash
# Get API Management Gateway URL
terraform output api_management_gateway_url

# Get API subscription keys
terraform output api_management_subscription_key

# Test API endpoints
curl -H "Ocp-Apim-Subscription-Key: <subscription_key>" https://<gateway_url>/api/health
curl -H "Ocp-Apim-Subscription-Key: <subscription_key>" https://<gateway_url>/api/users
curl -H "Ocp-Apim-Subscription-Key: <subscription_key>" https://<gateway_url>/auth/validate
curl -H "Ocp-Apim-Subscription-Key: <subscription_key>" https://<gateway_url>/data/analytics
```

### 1a. Configure API Management
```bash
# Access Developer Portal
terraform output api_management_portal_url

# API Endpoints Available:
# - Web Services API: /api (GET/POST operations for users, products, orders, health)
# - Authentication API: /auth (login, logout, validate token)
# - Data Services API: /data (analytics, reports, export)

# Test load balancing between IIS servers
for i in {1..10}; do
  curl -H "Ocp-Apim-Subscription-Key: <subscription_key>" \
       -H "X-Preferred-Backend: $((i % 2 + 1))" \
       https://<gateway_url>/api/health
done
```

### 2. Access Jump Host
```bash
# Use RDP client to connect to the Windows jump host
# RDP to: <jump_host_public_ip>
# Username: azureuser (or your configured admin_username)
# Password: Retrieve from Azure Key Vault
az keyvault secret show --vault-name <key_vault_name> --name vm-admin-password --query value -o tsv
```

### 3. Retrieve Passwords from Key Vault
```bash
# Get VM admin password
az keyvault secret show --vault-name <key_vault_name> --name vm-admin-password --query value -o tsv

# Get SQL admin password
az keyvault secret show --vault-name <key_vault_name> --name sql-admin-password --query value -o tsv

# List all secrets in Key Vault
az keyvault secret list --vault-name <key_vault_name> --query "[].name" -o table
```

### 4. Access File Shares
```bash
# Get storage account access key
az storage account keys list --account-name <storage_account_name> --resource-group <resource_group_name> --query "[0].value" -o tsv

# Mount file shares on Windows VMs (via RDP)
# Replace <storage_account_name> and <access_key> with actual values

# Mount shared-files share as Z: drive
net use Z: \\<storage_account_name>.file.core.windows.net\shared-files /user:Azure\<storage_account_name> <access_key> /persistent:yes

# Mount app-data share as Y: drive  
net use Y: \\<storage_account_name>.file.core.windows.net\app-data-share /user:Azure\<storage_account_name> <access_key> /persistent:yes

# Mount backup share as X: drive
net use X: \\<storage_account_name>.file.core.windows.net\backup-share /user:Azure\<storage_account_name> <access_key> /persistent:yes

# Verify mounted drives
net use
```

### 5. Connect to SQL Server VM
```bash
# Use RDP to connect to SQL Server VM
# RDP to: <sql_server_public_ip>
# Username: sqladmin (or your configured sql_admin_username)
# Password: Retrieve from Azure Key Vault
az keyvault secret show --vault-name <key_vault_name> --name sql-admin-password --query value -o tsv

# Connect to SQL Server using SQL Server Management Studio (SSMS) or Azure Data Studio
# Server: <sql_server_public_ip>,1433
# Authentication: SQL Server Authentication
# Username: sqladmin
# Password: (from Key Vault)
```

### 1a. Configure AWS Side VPN
Before the Azure VPN Gateway can connect, you need to configure the AWS side:

**In AWS Console:**
1. Create a Customer Gateway with Azure VPN Gateway public IP
2. Create a Virtual Private Gateway and attach to your VPC
3. Create a Site-to-Site VPN Connection
4. Update route tables to include Azure VNet CIDR (10.0.0.0/8)
5. Configure security groups to allow traffic from Azure

**AWS VPN Configuration Values Needed:**
```bash
# Get Azure VPN Gateway public IP for AWS Customer Gateway
terraform output vpn_gateway_public_ip

# Use Azure VNet CIDR for AWS route tables  
# Azure VNet: 10.0.0.0/8
# Your AWS VPC: 172.16.0.0/16 (or your actual CIDR)
```

### 1b. Verify VPN Connection
```bash
# Check VPN connection status in Azure
az network vpn-gateway show --name <vpn_gateway_name> --resource-group <resource_group_name> --query "vpnConnections[].{Name:name,Status:connectionStatus}" -o table

# Check AWS VPN connection status in AWS Console
# Ensure both Azure and AWS sides show the VPN as "Up"
```

### 2. VPN Connectivity Testing
```bash
# Check VPN connection status
az network vpn-connection show --name <connection_name> --resource-group <resource_group_name> --query connectionStatus

# Test connectivity from Azure to AWS (from jump host)
# RDP to jump host, then ping AWS resources
ping 172.16.1.10  # Replace with actual AWS private IP

# Test connectivity from AWS to Azure
# From AWS EC2 instance, ping Azure resources
ping 10.0.1.10    # Replace with actual Azure private IP
```

### 2. Connect to IIS Web Servers
```bash
# From Jump Host, connect to IIS web servers via RDP
# Get private IPs of web servers
terraform output webserver_private_ips

# RDP to web servers from jump host
# Server 1: <webserver_1_ip>:3389
# Server 2: <webserver_2_ip>:3389
# Username: azureuser
# Password: (from Key Vault)

# Test IIS is running on port 8080
# From jump host, test web servers
curl http://<webserver_1_ip>:8080
curl http://<webserver_2_ip>:8080

# From AWS, test Azure web servers through VPN
curl http://<webserver_1_ip>:8080
curl http://<webserver_2_ip>:8080
```

## Customization

### SQL Server VM Configuration
Customize the SQL Server virtual machine settings:

**VM Size and Storage:**
```hcl
sql_vm_size = "Standard_D4s_v3"        # VM size for SQL Server
sql_data_disk_size_gb = 128             # Data disk size in GB
sql_log_disk_size_gb = 64               # Log disk size in GB
```

**SQL Server Features:**
- SQL Server 2022 Developer Edition (free for dev/test)
- Automated patching on Sundays
- Automated backup to storage account
- Dedicated data disk (F:) and log disk (G:)
- SQL Server port 1433 and SQL Browser port 1434 enabled

### API Management Configuration
Customize the API Management service settings:

**Publisher Information:**
```hcl
api_management_publisher_name  = "My Organization"
api_management_publisher_email = "admin@myorganization.com"
```

**Pricing Tier:**
```hcl
api_management_sku_name = "Developer_1"  # Options: Developer_1, Basic_1, Basic_2, Standard_1, Standard_2, Premium_1, etc.
```

**Available APIs:**
- **Web Services API** (`/api`) - CRUD operations for users, products, orders, health checks
- **Authentication API** (`/auth`) - Login, logout, token validation services
- **Data Services API** (`/data`) - Analytics, reports, and data export services

**Load Balancing Features:**
- Round-robin distribution between IIS web servers
- Backend health monitoring
- Failover support
- Rate limiting (100 calls/minute, 1000 calls/day)
- CORS support for web applications

### IIS Web Servers Configuration
Customize the IIS web server virtual machines:

**VM Size:**
```hcl
webserver_vm_size = "Standard_B2s"  # VM size for IIS web servers
```

**Web Server Features:**
- Windows Server 2022 with IIS installed
- Listening on port 8080 for HTTP traffic
- Load balanced via API Management Gateway
- Accessible through Application Gateway
- Timezone set to "W. Europe Standard Time"

### Key Vault Configuration
Choose between creating a new Key Vault or using an existing one:

**Option 1: Create New Key Vault (Default)**
```hcl
use_existing_key_vault = false
key_vault_name = ""  # Auto-generated name will be used
```

**Option 2: Use Existing Key Vault**
```hcl
use_existing_key_vault      = true
key_vault_name             = "my-existing-keyvault"
key_vault_resource_group   = "my-existing-rg"
```

**Custom Secret Names**
```hcl
vm_admin_password_secret_name  = "my-vm-password"
sql_admin_password_secret_name = "my-sql-password"
```

### Changing VM Sizes
Update `jump_host_size` or `webserver_vm_size`:
```hcl
webserver_vm_size = "Standard_B2s"
jump_host_size = "Standard_B4ms"
```

### Adding Custom Tags
Modify `common_tags` in terraform.tfvars:
```hcl
common_tags = {
  Environment = "Production"
  Project     = "MyApp"
  CostCenter  = "IT-001"
  Owner       = "john.doe@company.com"
}
```

### Storage Account Configuration
Configure file shares and lifecycle management:

**File Share Settings:**
```hcl
file_share_quota_gb = 100                   # Default quota per share
```

**Lifecycle Management:**
```hcl
storage_lifecycle_delete_after_days = 30    # Auto-delete after 30 days
storage_cool_tier_after_days = 7            # Move to cool tier after 7 days  
storage_archive_tier_after_days = 15        # Move to archive tier after 15 days
```

**File Share Structure:**
- **shared-files** (100GB) - General shared storage
- **app-data-share** (200GB) - Application data storage
- **backup-share** (300GB) - Backup and archive storage

**Lifecycle Management Features:**
- Automatic deletion of blobs after 30 days
- Cost optimization through storage tiering
- Cleanup of incomplete uploads after 1 day
- Applies to: app-data/, logs/, backups/ containers

## API Management Architecture

### **API Gateway Pattern**
The API Management Gateway acts as a unified entry point for all APIs, providing:

```
External Clients
       ↓
API Management Gateway (10.0.5.0/24)
       ↓
Load Balancer (Round-Robin)
       ↓
IIS Web Server 1 (10.0.1.x:8080) ←→ IIS Web Server 2 (10.0.1.x:8080)
       ↓
SQL Server VM (10.0.4.x:1433)
```

### **API Endpoints & Features**

**Web Services API (`/api`)**
- `GET /api/health` - Health check endpoint
- `GET /api/users` - Retrieve user list
- `POST /api/users` - Create new user
- `GET /api/products` - Retrieve product catalog
- `GET/POST /api/orders` - Order management

**Authentication API (`/auth`)**
- `POST /auth/login` - User authentication
- `POST /auth/logout` - Session termination
- `GET /auth/validate` - Token validation

**Data Services API (`/data`)**
- `GET /data/analytics` - Analytics dashboard data
- `GET/POST /data/reports` - Report generation
- `POST /data/export` - Data export functionality

### **API Management Features**
- **Rate Limiting**: 100 calls/minute, 1000 calls/day per subscription
- **Load Balancing**: Automatic distribution between IIS servers
- **Health Monitoring**: Backend server health checks
- **Security**: Subscription key authentication, CORS support
- **Monitoring**: Request/response logging and analytics
- **Developer Portal**: API documentation and testing interface

### Regional Configuration
