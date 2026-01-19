# Application Gateway Configuration

# Public IP for Application Gateway
resource "azurerm_public_ip" "appgw" {
  name                = "${var.prefix}-appgw-pip"
  location            = azurerm_resource_group.main.location
  resource_group_name = azurerm_resource_group.main.name
  allocation_method   = "Static"
  sku                 = "Standard"

  tags = var.common_tags
}

# Application Gateway
resource "azurerm_application_gateway" "main" {
  name                = "${var.prefix}-appgw"
  location            = azurerm_resource_group.main.location
  resource_group_name = azurerm_resource_group.main.name

  sku {
    name     = "Standard_v2"
    tier     = "Standard_v2"
    capacity = 2
  }

  gateway_ip_configuration {
    name      = "gateway-ip-configuration"
    subnet_id = azurerm_subnet.appgw.id
  }

  frontend_port {
    name = "frontend-port"
    port = 80
  }

  frontend_ip_configuration {
    name                 = "frontend-ip-configuration"
    public_ip_address_id = azurerm_public_ip.appgw.id
  }

  backend_address_pool {
    name = "webserver1-pool"
  }

  backend_address_pool {
    name = "webserver2-pool"
  }

  backend_http_settings {
    name                  = "webserver-http-settings"
    cookie_based_affinity = "Disabled"
    path                  = "/"
    port                  = 8080
    protocol              = "Http"
    request_timeout       = 60
  }

  http_listener {
    name                           = "http-listener"
    frontend_ip_configuration_name = "frontend-ip-configuration"
    frontend_port_name             = "frontend-port"
    protocol                       = "Http"
  }

  request_routing_rule {
    name                       = "webserver1-routing-rule"
    rule_type                  = "Basic"
    http_listener_name         = "http-listener"
    backend_address_pool_name  = "webserver1-pool"
    backend_http_settings_name = "webserver-http-settings"
    priority                   = 1
  }

  tags = var.common_tags
}

# Backend Address Pool Association for Web Server 1
resource "azurerm_application_gateway_backend_address_pool_address" "webserver1" {
  name                    = "webserver1-address"
  backend_address_pool_id = "${azurerm_application_gateway.main.id}/backendAddressPools/webserver1-pool"
  ip_address              = azurerm_network_interface.webserver1.private_ip_address

  depends_on = [azurerm_application_gateway.main, azurerm_network_interface.webserver1]
}

# Backend Address Pool Association for Web Server 2
resource "azurerm_application_gateway_backend_address_pool_address" "webserver2" {
  name                    = "webserver2-address"
  backend_address_pool_id = "${azurerm_application_gateway.main.id}/backendAddressPools/webserver2-pool"
  ip_address              = azurerm_network_interface.webserver2.private_ip_address

  depends_on = [azurerm_application_gateway.main, azurerm_network_interface.webserver2]
}
