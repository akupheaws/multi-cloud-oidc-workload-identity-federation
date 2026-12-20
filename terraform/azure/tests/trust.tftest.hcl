mock_provider "azurerm" {}
variables {
  github          = { repository = "example/demo", owner_id = "123", repository_id = "456" }
  stage           = "dev"
  subscription_id = "11111111-1111-4111-8111-111111111111"
  tenant_id       = "22222222-2222-4222-8222-222222222222"
}
run "restricted_dev" {
  command = plan
  assert {
    condition = (
      output.expected_subject == "repo:example@123/demo@456:environment:azure-dev" &&
      azurerm_federated_identity_credential.github.subject == output.expected_subject &&
      one(azurerm_federated_identity_credential.github.audience) == "api://AzureADTokenExchange" &&
      azurerm_federated_identity_credential.github.issuer == "https://token.actions.githubusercontent.com" &&
      azurerm_role_assignment.read.role_definition_name == "Reader"
    )
    error_message = "Trust or access scope changed."
  }
}
run "isolated_production" {
  command = plan
  variables { stage = "prod" }
  assert {
    condition     = output.expected_subject == "repo:example@123/demo@456:environment:azure-prod"
    error_message = "Production needs its own subject."
  }
}
run "legacy_opt_in" {
  command = plan
  variables {
    github = { repository = "example/demo", owner_id = "123", repository_id = "456", format = "legacy" }
  }
  assert {
    condition     = output.expected_subject == "repo:example/demo:environment:azure-dev"
    error_message = "Unexpected legacy subject."
  }
}
