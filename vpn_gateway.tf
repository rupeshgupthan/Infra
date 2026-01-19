# Virtual Network Gateway Configuration for AWS to Azure connectivity

# Gateway Subnet (required for VPN Gateway)
resource "azurerm_subnet" "gateway" {
  name                 = "GatewaySubnet"  # Must be named "GatewaySubnet"
  resource_group_name  = azurerm_resource_group.main.name
  virtual_network_name = azurerm_virtual_network.main.name
  address_prefixes     = ["10.0.255.0/27"]  # /27 is minimum size for gateway subnet
}

# Public IP for VPN Gateway
resource "azurerm_public_ip" "vpn_gateway" {
  name                = "${var.prefix}-vpn-gateway-pip"
  location            = azurerm_resource_group.main.location
  resource_group_name = azurerm_resource_group.main.name
  allocation_method   = "Static"
  sku                 = "Standard"

  tags = var.common_tags
}

# Virtual Network Gateway
resource "azurerm_virtual_network_gateway" "main" {
  name                = "${var.prefix}-vpn-gateway"
  location            = azurerm_resource_group.main.location
  resource_group_name = azurerm_resource_group.main.name

  type     = "Vpn"
  vpn_type = "RouteBased"

  active_active = false
  enable_bgp    = var.enable_bgp
  sku           = var.vpn_gateway_sku

  ip_configuration {
    name                          = "vnetGatewayConfig"
    public_ip_address_id          = azurerm_public_ip.vpn_gateway.id
    private_ip_address_allocation = "Dynamic"
    subnet_id                     = azurerm_subnet.gateway.id
  }

  tags = var.common_tags
}

# Local Network Gateway (represents AWS VPC)
resource "azurerm_local_network_gateway" "aws" {
  name                = "${var.prefix}-aws-local-gateway"
  location            = azurerm_resource_group.main.location
  resource_group_name = azurerm_resource_group.main.name
  gateway_address     = var.aws_vpn_gateway_ip
  address_space       = var.aws_vpc_cidr_blocks

  tags = var.common_tags
}

# Virtual Network Gateway Connection
resource "azurerm_virtual_network_gateway_connection" "aws" {
  name                = "${var.prefix}-aws-connection"
  location            = azurerm_resource_group.main.location
  resource_group_name = azurerm_resource_group.main.name

  type                       = "IPsec"
  virtual_network_gateway_id = azurerm_virtual_network_gateway.main.id
  local_network_gateway_id   = azurerm_local_network_gateway.aws.id

  shared_key = var.vpn_shared_key

  tags = var.common_tags
}

# Route Table for directing AWS traffic through VPN Gateway
resource "azurerm_route_table" "aws_routes" {
  name                = "${var.prefix}-aws-routes"
  location            = azurerm_resource_group.main.location
  resource_group_name = azurerm_resource_group.main.name

  dynamic "route" {
    for_each = var.aws_vpc_cidr_blocks
    content {
      name                   = "route-to-aws-${replace(route.value, "/", "-")}"
      address_prefix         = route.value
      next_hop_type          = "VirtualNetworkGateway"
    }
  }

  tags = var.common_tags
}

# Associate route table with webserver subnet
resource "azurerm_subnet_route_table_association" "webserver_aws_routes" {
  subnet_id      = azurerm_subnet.webserver.id
  route_table_id = azurerm_route_table.aws_routes.id
}

# Associate route table with jump host subnet
resource "azurerm_subnet_route_table_association" "jumphost_aws_routes" {
  subnet_id      = azurerm_subnet.jump_host.id
  route_table_id = azurerm_route_table.aws_routes.id
}

# Associate route table with database subnet
resource "azurerm_subnet_route_table_association" "database_aws_routes" {
  subnet_id      = azurerm_subnet.database.id
  route_table_id = azurerm_route_table.aws_routes.id
}

# Network Security Group rule to allow traffic from AWS
resource "azurerm_network_security_rule" "allow_aws_traffic" {
  name                        = "AllowAWSTraffic"
  priority                    = 100
  direction                   = "Inbound"
  access                      = "Allow"
  protocol                    = "*"
  source_port_range           = "*"
  destination_port_range      = "*"
  source_address_prefixes     = var.aws_vpc_cidr_blocks
  destination_address_prefix  = "VirtualNetwork"
  resource_group_name         = azurerm_resource_group.main.name
  network_security_group_name = azurerm_network_security_group.jump_host.name
}

# Network Security Group rule for webserver to allow AWS traffic
resource "azurerm_network_security_rule" "allow_aws_to_webserver" {
  name                        = "AllowAWSToWebserver"
  priority                    = 100
  direction                   = "Inbound"
  access                      = "Allow"
  protocol                    = "Tcp"
  source_port_range           = "*"
  destination_port_range      = "8080"
  source_address_prefixes     = var.aws_vpc_cidr_blocks
  destination_address_prefix  = "VirtualNetwork"
  resource_group_name         = azurerm_resource_group.main.name
  network_security_group_name = azurerm_network_security_group.webserver.name
}
