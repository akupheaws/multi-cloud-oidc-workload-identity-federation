variable "subscription_id" { type = string }
variable "tenant_id" { type = string }
variable "location" { default = "eastus" }
provider "azurerm" {
  features {}
  subscription_id                 = var.subscription_id
  tenant_id                       = var.tenant_id
  resource_provider_registrations = "none"
}
locals { name = "gha-${var.github.repository_id}-${var.stage}" }
resource "azurerm_resource_group" "probe" {
  name     = "rg-${local.name}"
  location = var.location
}
resource "azurerm_user_assigned_identity" "probe" {
  name                = local.name
  location            = var.location
  resource_group_name = azurerm_resource_group.probe.name
}
resource "azurerm_federated_identity_credential" "github" {
  name                      = "github-actions"
  user_assigned_identity_id = azurerm_user_assigned_identity.probe.id
  issuer                    = module.identity.issuer
  audience                  = ["api://AzureADTokenExchange"]
  subject                   = module.identity.subject
}
resource "azurerm_role_assignment" "read" {
  role_definition_name = "Reader"
  scope                = azurerm_resource_group.probe.id
  principal_id         = azurerm_user_assigned_identity.probe.principal_id
  principal_type       = "ServicePrincipal"
}
output "variables" {
  value = { AZURE_CLIENT_ID = azurerm_user_assigned_identity.probe.client_id, AZURE_SUBSCRIPTION_ID = var.subscription_id, AZURE_TENANT_ID = var.tenant_id, AZURE_GROUP = azurerm_resource_group.probe.name }
}
