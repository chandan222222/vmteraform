terraform {
  required_providers {
    azurerm = {
      source  = "hashicorp/azurerm"
      version = "4.58.0"
    }
  }

  backend "azurerm" {
    resource_group_name  = "rgdocker"
    storage_account_name = "tuktukstorage"
    container_name       = "tfstate"
    key                  = "tuktuk.terraform.tfstate"
    # Optional: Add subscription_id here if the storage is in a different sub
    # subscription_id    = "90131466-dd40-48c8-994c-5dbe4a5276bf"
  }
}

provider "azurerm" {
  features {}
  subscription_id = "90131466-dd40-48c8-994c-5dbe4a5276bf"
}