terraform {
  required_version = ">= 1.10, < 2"
  required_providers {
    google = { source = "hashicorp/google", version = "= 7.46.2" }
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
  cloud  = "gcp"
  stage  = var.stage
  github = var.github
}
output "expected_subject" { value = module.identity.subject }
output "github_environment" { value = module.identity.environment }
