variable "project_id" { type = string }
provider "google" { project = var.project_id }
locals {
  name      = "gha-${var.github.repository_id}-${var.stage}"
  principal = "${var.github.repository_id}:${module.identity.environment}"
  checks = [
    "assertion.repository_owner_id == '${var.github.owner_id}'",
    "assertion.repository_id == '${var.github.repository_id}'",
    "assertion.sub == '${module.identity.subject}'",
    "assertion.ref == 'refs/heads/main'",
    "assertion.event_name == 'workflow_dispatch'",
    "assertion.workflow_ref == '${var.github.repository}/.github/workflows/gcp-oidc.yml@refs/heads/main'"
  ]
}
resource "google_iam_workload_identity_pool" "github" {
  workload_identity_pool_id = local.name
}
resource "google_iam_workload_identity_pool_provider" "github" {
  workload_identity_pool_id          = google_iam_workload_identity_pool.github.workload_identity_pool_id
  workload_identity_pool_provider_id = "github"
  attribute_mapping = {
    "google.subject"          = "assertion.repository_id + ':' + assertion.environment"
    "attribute.repository_id" = "assertion.repository_id"
  }
  attribute_condition = join(" && ", local.checks)
  # Use the canonical provider URL as the default audience.
  oidc { issuer_uri = module.identity.issuer }
}
resource "google_service_account" "probe" { account_id = local.name }
resource "google_service_account_iam_member" "impersonate" {
  service_account_id = google_service_account.probe.name
  role               = "roles/iam.workloadIdentityUser"
  member             = "principal://iam.googleapis.com/${google_iam_workload_identity_pool.github.name}/subject/${local.principal}"
}
resource "google_project_iam_custom_role" "probe" {
  role_id     = replace(local.name, "-", "_")
  title       = "GitHub project metadata ${local.name}"
  permissions = ["resourcemanager.projects.get"]
}
resource "google_project_iam_member" "read" {
  project = var.project_id
  role    = google_project_iam_custom_role.probe.name
  member  = "serviceAccount:${google_service_account.probe.email}"
}
output "variables" {
  value = { GCP_PROVIDER = google_iam_workload_identity_pool_provider.github.name, GCP_SERVICE_ACCOUNT = google_service_account.probe.email, GCP_PROJECT_ID = var.project_id }
}
