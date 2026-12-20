variable "github" {
  type = object({
    repository    = string
    owner_id      = string
    repository_id = string
    format        = optional(string, "immutable")
  })
  validation {
    condition = (
      can(regex("^[a-zA-Z0-9][a-zA-Z0-9-]*/[a-zA-Z0-9_.-]+$", var.github.repository)) &&
      can(regex("^[1-9][0-9]{0,18}$", var.github.owner_id)) &&
      can(regex("^[1-9][0-9]{0,18}$", var.github.repository_id)) &&
      contains(["immutable", "legacy"], var.github.format)
    )
    error_message = "Use an exact owner/repository, numeric IDs and immutable or legacy format."
  }
}
variable "cloud" {
  type = string
  validation {
    condition     = contains(["aws", "azure", "gcp"], var.cloud)
    error_message = "Select aws, azure or gcp."
  }
}
variable "stage" {
  type = string
  validation {
    condition     = contains(["dev", "prod"], var.stage)
    error_message = "Select dev or prod."
  }
}
locals {
  pair        = split("/", var.github.repository)
  immutable   = "${local.pair[0]}@${var.github.owner_id}/${try(local.pair[1], "")}@${var.github.repository_id}"
  slug        = var.github.format == "immutable" ? local.immutable : var.github.repository
  environment = "${var.cloud}-${var.stage}"
}
output "issuer" { value = "https://token.actions.githubusercontent.com" }
output "subject" { value = "repo:${local.slug}:environment:${local.environment}" }
output "environment" { value = local.environment }
