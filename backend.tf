terraform {
  backend "azurerm" {
    resource_group_name  = "rg-terraformdevops-001"
    storage_account_name = "stterraformdevopss1"
    container_name       = "tfstate"
    key                  = "terraform.tfstate"
    use_azuread_auth     = true
    use_oidc             = true
  }
}
