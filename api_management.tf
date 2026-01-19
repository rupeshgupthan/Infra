# API Management Configuration

# API Management Gateway
resource "azurerm_api_management" "main" {
  name                = "${var.prefix}-apim"
  location            = azurerm_resource_group.main.location
  resource_group_name = azurerm_resource_group.main.name
  publisher_name      = var.api_management_publisher_name
  publisher_email     = var.api_management_publisher_email
  sku_name            = var.api_management_sku_name

  # Virtual Network Configuration
  virtual_network_type = "Internal"
  virtual_network_configuration {
    subnet_id = azurerm_subnet.apim.id
  }

  # Security Configuration
  protocols {
    enable_http2 = true
  }

  security {
    enable_frontend_tls10 = false
    enable_frontend_tls11 = false
    enable_backend_tls10  = false
    enable_backend_tls11  = false
    enable_frontend_ssl30 = false
    enable_backend_ssl30  = false
  }

  # Identity Configuration
  identity {
    type = "SystemAssigned"
  }

  tags = var.common_tags
}

# Backend configuration for IIS Web Servers
resource "azurerm_api_management_backend" "iis_servers" {
  count               = length(azurerm_windows_virtual_machine.webserver)
  name                = "iis-backend-${count.index + 1}"
  resource_group_name = azurerm_resource_group.main.name
  api_management_name = azurerm_api_management.main.name
  protocol            = "http"
  url                 = "http://${azurerm_network_interface.webserver[count.index].private_ip_address}:8080"
  
  proxy {
    url      = "http://${azurerm_network_interface.webserver[count.index].private_ip_address}:8080"
    username = ""
    password = ""
  }

  title       = "IIS Web Server ${count.index + 1}"
  description = "Backend for IIS Web Server ${count.index + 1} running on port 8080"
}

# API Definition for Web Services
resource "azurerm_api_management_api" "web_api" {
  name                = "web-services-api"
  resource_group_name = azurerm_resource_group.main.name
  api_management_name = azurerm_api_management.main.name
  revision            = "1"
  display_name        = "Web Services API"
  path                = "api"
  protocols           = ["https", "http"]
  description         = "API for web services hosted on IIS servers"

  import {
    content_format = "openapi+json"
    content_value = jsonencode({
      openapi = "3.0.1"
      info = {
        title       = "Web Services API"
        description = "API for web services hosted on IIS servers"
        version     = "1.0"
      }
      servers = [
        {
          url = "https://${azurerm_api_management.main.gateway_url}/api"
        }
      ]
      paths = {
        "/health" = {
          get = {
            summary     = "Health Check"
            description = "Check the health status of the web service"
            responses = {
              "200" = {
                description = "Successful response"
                content = {
                  "application/json" = {
                    schema = {
                      type = "object"
                      properties = {
                        status = {
                          type = "string"
                        }
                        timestamp = {
                          type = "string"
                        }
                      }
                    }
                  }
                }
              }
            }
          }
        }
        "/users" = {
          get = {
            summary     = "Get Users"
            description = "Retrieve list of users"
            responses = {
              "200" = {
                description = "List of users"
                content = {
                  "application/json" = {
                    schema = {
                      type = "array"
                      items = {
                        type = "object"
                        properties = {
                          id = {
                            type = "integer"
                          }
                          name = {
                            type = "string"
                          }
                          email = {
                            type = "string"
                          }
                        }
                      }
                    }
                  }
                }
              }
            }
          }
          post = {
            summary     = "Create User"
            description = "Create a new user"
            requestBody = {
              content = {
                "application/json" = {
                  schema = {
                    type = "object"
                    properties = {
                      name = {
                        type = "string"
                      }
                      email = {
                        type = "string"
                      }
                    }
                    required = ["name", "email"]
                  }
                }
              }
            }
            responses = {
              "201" = {
                description = "User created successfully"
              }
              "400" = {
                description = "Bad request"
              }
            }
          }
        }
        "/products" = {
          get = {
            summary     = "Get Products"
            description = "Retrieve list of products"
            responses = {
              "200" = {
                description = "List of products"
                content = {
                  "application/json" = {
                    schema = {
                      type = "array"
                      items = {
                        type = "object"
                        properties = {
                          id = {
                            type = "integer"
                          }
                          name = {
                            type = "string"
                          }
                          price = {
                            type = "number"
                          }
                        }
                      }
                    }
                  }
                }
              }
            }
          }
        }
        "/orders" = {
          get = {
            summary     = "Get Orders"
            description = "Retrieve list of orders"
            responses = {
              "200" = {
                description = "List of orders"
              }
            }
          }
          post = {
            summary     = "Create Order"
            description = "Create a new order"
            responses = {
              "201" = {
                description = "Order created successfully"
              }
            }
          }
        }
      }
    })
  }
}

# Load Balancing Policy for Multiple IIS Backends
resource "azurerm_api_management_api_policy" "web_api_policy" {
  api_name            = azurerm_api_management_api.web_api.name
  api_management_name = azurerm_api_management.main.name
  resource_group_name = azurerm_resource_group.main.name

  xml_content = <<XML
<policies>
    <inbound>
        <base />
        <choose>
            <when condition="@(context.Request.Headers.GetValueOrDefault("X-Preferred-Backend","") == "1")">
                <set-backend-service backend-id="iis-backend-1" />
            </when>
            <when condition="@(context.Request.Headers.GetValueOrDefault("X-Preferred-Backend","") == "2")">
                <set-backend-service backend-id="iis-backend-2" />
            </when>
            <otherwise>
                <choose>
                    <when condition="@(context.RequestId.GetHashCode() % 2 == 0)">
                        <set-backend-service backend-id="iis-backend-1" />
                    </when>
                    <otherwise>
                        <set-backend-service backend-id="iis-backend-2" />
                    </otherwise>
                </choose>
            </otherwise>
        </choose>
        <rate-limit calls="100" renewal-period="60" />
        <quota calls="1000" renewal-period="86400" />
        <cors>
            <allowed-origins>
                <origin>*</origin>
            </allowed-origins>
            <allowed-methods>
                <method>GET</method>
                <method>POST</method>
                <method>PUT</method>
                <method>DELETE</method>
                <method>OPTIONS</method>
            </allowed-methods>
            <allowed-headers>
                <header>*</header>
            </allowed-headers>
        </cors>
    </inbound>
    <backend>
        <base />
    </backend>
    <outbound>
        <base />
        <set-header name="X-Powered-By" exists-action="delete" />
        <set-header name="Server" exists-action="delete" />
        <set-header name="X-Backend-Server" exists-action="override">
            <value>@(context.Backend.BackendId)</value>
        </set-header>
    </outbound>
    <on-error>
        <base />
        <set-variable name="requestId" value="@(context.RequestId)" />
        <return-response>
            <set-status code="500" reason="Internal Server Error" />
            <set-header name="Content-Type" exists-action="override">
                <value>application/json</value>
            </set-header>
            <set-body>@{
                return new JObject(
                    new JProperty("error", "Internal Server Error"),
                    new JProperty("requestId", context.Variables["requestId"]),
                    new JProperty("timestamp", DateTime.UtcNow.ToString("yyyy-MM-ddTHH:mm:ssZ"))
                ).ToString();
            }</set-body>
        </return-response>
    </on-error>
</policies>
XML
}

# Backend Pool for Load Balancing - Using first IIS server as primary
resource "azurerm_api_management_backend" "iis_pool" {
  name                = "iis-backend-pool"
  resource_group_name = azurerm_resource_group.main.name
  api_management_name = azurerm_api_management.main.name
  protocol            = "http"
  url                 = "http://${azurerm_network_interface.webserver[0].private_ip_address}:8080"
  
  proxy {
    url      = "http://${azurerm_network_interface.webserver[0].private_ip_address}:8080"
    username = ""
    password = ""
  }

  title       = "IIS Backend Pool"
  description = "Load balanced pool of IIS web servers"
}

# API for Authentication Services
resource "azurerm_api_management_api" "auth_api" {
  name                = "auth-api"
  resource_group_name = azurerm_resource_group.main.name
  api_management_name = azurerm_api_management.main.name
  revision            = "1"
  display_name        = "Authentication API"
  path                = "auth"
  protocols           = ["https"]
  description         = "Authentication and authorization services"

  import {
    content_format = "openapi+json"
    content_value = jsonencode({
      openapi = "3.0.1"
      info = {
        title       = "Authentication API"
        description = "Authentication and authorization services"
        version     = "1.0"
      }
      paths = {
        "/login" = {
          post = {
            summary     = "User Login"
            description = "Authenticate user and return token"
            responses = {
              "200" = {
                description = "Login successful"
              }
              "401" = {
                description = "Invalid credentials"
              }
            }
          }
        }
        "/logout" = {
          post = {
            summary     = "User Logout"
            description = "Invalidate user session"
            responses = {
              "200" = {
                description = "Logout successful"
              }
            }
          }
        }
        "/validate" = {
          get = {
            summary     = "Validate Token"
            description = "Validate authentication token"
            responses = {
              "200" = {
                description = "Token valid"
              }
              "401" = {
                description = "Token invalid"
              }
            }
          }
        }
      }
    })
  }
}

# API for Data Services
resource "azurerm_api_management_api" "data_api" {
  name                = "data-api"
  resource_group_name = azurerm_resource_group.main.name
  api_management_name = azurerm_api_management.main.name
  revision            = "1"
  display_name        = "Data Services API"
  path                = "data"
  protocols           = ["https"]
  description         = "Data processing and analytics services"

  import {
    content_format = "openapi+json"
    content_value = jsonencode({
      openapi = "3.0.1"
      info = {
        title       = "Data Services API"
        description = "Data processing and analytics services"
        version     = "1.0"
      }
      paths = {
        "/analytics" = {
          get = {
            summary     = "Get Analytics"
            description = "Retrieve analytics data"
            responses = {
              "200" = {
                description = "Analytics data"
              }
            }
          }
        }
        "/reports" = {
          get = {
            summary     = "Get Reports"
            description = "Retrieve reports"
            responses = {
              "200" = {
                description = "Report data"
              }
            }
          }
          post = {
            summary     = "Generate Report"
            description = "Generate a new report"
            responses = {
              "201" = {
                description = "Report generated"
              }
            }
          }
        }
        "/export" = {
          post = {
            summary     = "Export Data"
            description = "Export data in various formats"
            responses = {
              "200" = {
                description = "Export successful"
              }
            }
          }
        }
      }
    })
  }
}

# Subscription for external API consumers
resource "azurerm_api_management_subscription" "primary" {
  api_management_name = azurerm_api_management.main.name
  resource_group_name = azurerm_resource_group.main.name
  display_name        = "Primary Subscription"
  state               = "active"
  allow_tracing       = true
}

# Named Values for Configuration
resource "azurerm_api_management_named_value" "backend_timeout" {
  name                = "backend-timeout"
  resource_group_name = azurerm_resource_group.main.name
  api_management_name = azurerm_api_management.main.name
  display_name        = "Backend Timeout"
  value               = "30"
}

resource "azurerm_api_management_named_value" "rate_limit" {
  name                = "rate-limit"
  resource_group_name = azurerm_resource_group.main.name
  api_management_name = azurerm_api_management.main.name
  display_name        = "Rate Limit"
  value               = "100"
}
