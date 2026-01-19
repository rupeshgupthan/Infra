# Storage Account Configuration

# Storage Account
resource "azurerm_storage_account" "main" {
  name                     = "${replace(var.prefix, "-", "")}storage${random_string.storage_suffix.result}"
  resource_group_name      = azurerm_resource_group.main.name
  location                 = azurerm_resource_group.main.location
  account_tier             = "Standard"
  account_replication_type = "LRS"
  account_kind             = "StorageV2"
  
  # Enable secure transfer
  https_traffic_only_enabled = true
  min_tls_version           = "TLS1_2"
  
  # Enable blob versioning and lifecycle management
  blob_properties {
    versioning_enabled = true
    delete_retention_policy {
      days = 30
    }
    container_delete_retention_policy {
      days = 30
    }
  }

  # Enable file share features
  share_properties {
    retention_policy {
      days = 30
    }
  }

  tags = var.common_tags
}

# Random string for storage account name uniqueness
resource "random_string" "storage_suffix" {
  length  = 6
  special = false
  upper   = false
}

# Storage Container for application data
resource "azurerm_storage_container" "app_data" {
  name                  = "app-data"
  storage_account_name  = azurerm_storage_account.main.name
  container_access_type = "private"
}

# Storage Container for backups
resource "azurerm_storage_container" "backups" {
  name                  = "backups"
  storage_account_name  = azurerm_storage_account.main.name
  container_access_type = "private"
}

# Storage Container for logs
resource "azurerm_storage_container" "logs" {
  name                  = "logs"
  storage_account_name  = azurerm_storage_account.main.name
  container_access_type = "private"
}

# File Share for shared storage
resource "azurerm_storage_share" "shared" {
  name                 = "shared-files"
  storage_account_name = azurerm_storage_account.main.name
  quota                = var.file_share_quota_gb
}

# Additional File Shares for different purposes
resource "azurerm_storage_share" "app_data" {
  name                 = "app-data-share"
  storage_account_name = azurerm_storage_account.main.name
  quota                = var.file_share_quota_gb * 2
}

resource "azurerm_storage_share" "backups" {
  name                 = "backup-share"
  storage_account_name = azurerm_storage_account.main.name
  quota                = var.file_share_quota_gb * 3
}

# Storage Management Policy for automatic lifecycle management
resource "azurerm_storage_management_policy" "lifecycle" {
  storage_account_id = azurerm_storage_account.main.id

  rule {
    name    = "delete-old-blobs"
    enabled = true
    filters {
      blob_types   = ["blockBlob"]
      prefix_match = ["app-data/", "logs/", "backups/"]
    }
    actions {
      base_blob {
        delete_after_days_since_modification_greater_than = var.storage_lifecycle_delete_after_days
      }
      snapshot {
        delete_after_days_since_creation_greater_than = var.storage_lifecycle_delete_after_days
      }
    }
  }

  rule {
    name    = "move-to-cool-storage"
    enabled = true
    filters {
      blob_types   = ["blockBlob"]
      prefix_match = ["app-data/", "logs/"]
    }
    actions {
      base_blob {
        tier_to_cool_after_days_since_modification_greater_than = var.storage_cool_tier_after_days
        tier_to_archive_after_days_since_modification_greater_than = var.storage_archive_tier_after_days
      }
    }
  }

  rule {
    name    = "cleanup-incomplete-uploads"
    enabled = true
    filters {
      blob_types = ["blockBlob"]
    }
    actions {
      base_blob {
        delete_after_days_since_modification_greater_than = 1
      }
    }
  }
}
