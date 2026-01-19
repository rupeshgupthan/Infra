# Azure Key Vault Configuration

# Get current client configuration
data "azurerm_client_config" "current" {}

# Data source for existing Key Vault (if using existing)
data "azurerm_key_vault" "existing" {
  count               = var.use_existing_key_vault ? 1 : 0
  name                = var.key_vault_name
  resource_group_name = var.key_vault_resource_group
}

# Create new Key Vault (if not using existing)
resource "azurerm_key_vault" "main" {
  count                       = var.use_existing_key_vault ? 0 : 1
  name                        = var.key_vault_name != "" ? var.key_vault_name : "${var.prefix}-kv-${random_string.key_vault_suffix.result}"
  location                    = azurerm_resource_group.main.location
  resource_group_name         = azurerm_resource_group.main.name
  enabled_for_disk_encryption = true
  tenant_id                   = data.azurerm_client_config.current.tenant_id
  soft_delete_retention_days  = 7
  purge_protection_enabled    = false
  sku_name                    = "standard"

  access_policy {
    tenant_id = data.azurerm_client_config.current.tenant_id
    object_id = data.azurerm_client_config.current.object_id

    key_permissions = [
      "Get",
    ]

    secret_permissions = [
      "Get",
      "List",
      "Set",
      "Delete",
      "Recover",
      "Backup",
      "Restore"
    ]

    storage_permissions = [
      "Get",
    ]
  }

  tags = var.common_tags
}

# Random string for Key Vault name uniqueness
resource "random_string" "key_vault_suffix" {
  length  = 6
  special = false
  upper   = false
}

# Local value to determine which Key Vault to use
locals {
  key_vault_id = var.use_existing_key_vault ? data.azurerm_key_vault.existing[0].id : azurerm_key_vault.main[0].id
  key_vault_uri = var.use_existing_key_vault ? data.azurerm_key_vault.existing[0].vault_uri : azurerm_key_vault.main[0].vault_uri
}

# Data source to get VM admin password from Key Vault
data "azurerm_key_vault_secret" "vm_admin_password" {
  name         = var.vm_admin_password_secret_name
  key_vault_id = local.key_vault_id
  
  depends_on = [azurerm_key_vault_secret.vm_admin_password]
}

# Data source to get SQL admin password from Key Vault
data "azurerm_key_vault_secret" "sql_admin_password" {
  name         = var.sql_admin_password_secret_name
  key_vault_id = local.key_vault_id
  
  depends_on = [azurerm_key_vault_secret.sql_admin_password]
}

# Store VM admin password in Key Vault (only if creating new secrets)
resource "azurerm_key_vault_secret" "vm_admin_password" {
  count        = var.use_existing_key_vault ? 0 : 1
  name         = var.vm_admin_password_secret_name
  value        = random_password.admin_password.result
  key_vault_id = local.key_vault_id

  depends_on = [azurerm_key_vault.main]
}

# Store SQL admin password in Key Vault (only if creating new secrets)
resource "azurerm_key_vault_secret" "sql_admin_password" {
  count        = var.use_existing_key_vault ? 0 : 1
  name         = var.sql_admin_password_secret_name
  value        = random_password.sql_password.result
  key_vault_id = local.key_vault_id

  depends_on = [azurerm_key_vault.main]
}
