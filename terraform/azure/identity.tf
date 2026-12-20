terraform {
  required_version = ">= 1.10, < 2"
  required_providers {
    azurerm = { source = "hashicorp/azurerm", version = "= 4.81.0" }
  }
}
variable "github" {
  type = object({
    repository    = string
    owner_id      = string
    repository_id = string
    format        = optional(string, "immutable")
  })
}
variable "stage" { type = string }
module "identity" {
  source = "../modules/subject"
  cloud  = "azure"
  stage  = var.stage
  github = var.github
}
output "expected_subject" { value = module.identity.subject }
output "github_environment" { value = module.identity.environment }
