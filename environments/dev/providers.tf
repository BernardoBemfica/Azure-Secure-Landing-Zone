terraform {
  required_version = ">= 1.9.0"

  required_providers {
    azurerm = {
      source  = "hashicorp/azurerm"
      version = "~> 5.16"
    }
    random = {
      source  = "hashicorp/random"
      version = "~> 3.7"
    }
    time = {
      source  = "hashicorp/time"
      version = "~> 0.14"
    }
  }

  # Remote state in Azure Storage, accessed with Entra ID (no storage keys).
  # Values come from backend.hcl (see backend.hcl.example) or the pipeline.
  backend "azurerm" {
    use_azuread_auth = true
  }
}

provider "azurerm" {
  subscription_id = var.subscription_id

  # azurerm v5 no longer registers resource providers by default; register
  # only what this configuration uses (least privilege for the pipeline).
  resource_provider_registrations = "none"
  resource_providers_to_register = [
    "Microsoft.Insights",
    "Microsoft.KeyVault",
    "Microsoft.ManagedIdentity",
    "Microsoft.Network",
    "Microsoft.OperationalInsights",
    "Microsoft.PolicyInsights",
    "Microsoft.Security",
  ]

  # Talk to Storage data planes with Entra ID rather than shared keys.
  storage_use_azuread = true

  features {
    key_vault {
      # Never purge a soft-deleted vault on destroy; purge protection is on anyway.
      purge_soft_delete_on_destroy = false
    }
  }
}
