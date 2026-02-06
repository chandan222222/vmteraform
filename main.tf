resource "azurerm_resource_group" "rgdocker" {
 name="rgtuktuk" 
 location = "Central US"
}
resource "azurerm_virtual_network" "rgnetwork" {
    depends_on = [ azurerm_resource_group.rgdocker ]
    name = "vnet-tuk"
    address_space = ["90.0.0.0/28"]
    resource_group_name = azurerm_resource_group.rgdocker.name
    location =azurerm_resource_group.rgdocker.location
}
resource "azurerm_subnet" "rgsubnet" {
    depends_on = [ azurerm_virtual_network.rgnetwork ]
    name = "subnet-tuk"
    resource_group_name = azurerm_resource_group.rgdocker.name
    virtual_network_name = azurerm_virtual_network.rgnetwork.name
    address_prefixes = ["90.0.0.0/29"]
    
}
resource "azurerm_network_interface" "rginterface" {
    depends_on = [ azurerm_subnet.rgsubnet ]
    name = "nic-tuk"
    resource_group_name = azurerm_resource_group.rgdocker.name
    location = azurerm_resource_group.rgdocker.location

   
    ip_configuration {
      name = "internalnic"
      private_ip_address_allocation = "Dynamic"
      subnet_id=azurerm_subnet.rgsubnet.id
    }
}

# resource "azurerm_linux_virtual_machine" "rgvm" {
#     depends_on = [ azurerm_network_interface.rginterface ]
#     name = "vm-tuk"
#     resource_group_name = azurerm_resource_group.rgdocker.name
#     location = azurerm_resource_group.rgdocker.location
#     size = "Standard_L2aos_v4"
#     admin_username = "tuktukadmin"
#     network_interface_ids = [azurerm_network_interface.rginterface.id]
#     admin_password = "tuktuk@123"
#     disable_password_authentication = false
#     os_disk {
#         caching = "ReadWrite"
#         storage_account_type = "Standard_LRS"
#     }
#     source_image_reference {
#         publisher = "Canonical"
#         offer = "ubuntu-24_04-lts"
#         sku = "server"
#         version = "latest"
#     }
#     computer_name = "tuktukvm"
    
# }
resource "azurerm_public_ip" "rgpublicip" {
    depends_on = [ azurerm_linux_virtual_machine.rgvm ]
    name = "pip-tuk"
    resource_group_name = azurerm_resource_group.rgdocker.name
    location = azurerm_resource_group.rgdocker.location
    allocation_method = "Static"
    sku = "Standard"
}

# Get current Azure Client Data (needed for Access Policies)
# 1. This gets your account details so the Vault knows who you are
data "azurerm_client_config" "current" {}

# 2. This creates the missing Key Vault
resource "azurerm_key_vault" "tuktuk_vault" {
  name                        = "kv-tuktuk-unique-01" # This name must be unique across all of Azure
  location                    = azurerm_resource_group.rgdocker.location
  resource_group_name         = azurerm_resource_group.rgdocker.name
  tenant_id                   = data.azurerm_client_config.current.tenant_id
  sku_name                    = "standard"
  soft_delete_retention_days  = 7

  # This policy gives YOU permission to create secrets inside it
  access_policy {
    tenant_id = data.azurerm_client_config.current.tenant_id
    object_id = data.azurerm_client_config.current.object_id

    secret_permissions = ["Get", "List", "Set", "Delete", "Purge"]
  }
}
# 3. Save Username to Key Vault
resource "azurerm_key_vault_secret" "vm_user" {
  name         = "vm-username"
  value        = "tuktukadmin"
  key_vault_id = azurerm_key_vault.tuktuk_vault.id
}

# 4. Save Password to Key Vault
resource "azurerm_key_vault_secret" "vm_password" {
  name         = "vm-password"
  value        = "tuktuk@1234567" # Use a stronger password!
  key_vault_id = azurerm_key_vault.tuktuk_vault.id
}

# 5. Updated VM Resource
resource "azurerm_linux_virtual_machine" "rgvm" {
    depends_on = [ azurerm_network_interface.rginterface ]
  name                            = "vm-tuk"
  resource_group_name             = azurerm_resource_group.rgdocker.name
  location                        = azurerm_resource_group.rgdocker.location
  size                            = "Standard_L2aos_v4" # Changed to B1s to save you money!
  admin_username                  = azurerm_key_vault_secret.vm_user.value
  admin_password                  = azurerm_key_vault_secret.vm_password.value
  disable_password_authentication = false
  network_interface_ids           = [azurerm_network_interface.rginterface.id]

  os_disk {
    caching              = "ReadWrite"
    storage_account_type = "Standard_LRS"
  }

  source_image_reference {
    publisher = "Canonical"
    offer     = "ubuntu-24_04-lts"
    sku       = "server"
    version   = "latest"
  }
}