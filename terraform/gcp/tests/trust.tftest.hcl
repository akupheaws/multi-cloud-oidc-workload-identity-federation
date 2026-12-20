mock_provider "google" {}
variables {
  github     = { repository = "example/demo", owner_id = "123", repository_id = "456" }
  stage      = "dev"
  project_id = "example-oidc"
}
run "restricted_dev" {
  command = plan
  assert {
    condition = (
      output.expected_subject == "repo:example@123/demo@456:environment:gcp-dev" &&
      strcontains(google_iam_workload_identity_pool_provider.github.attribute_condition, output.expected_subject) &&
      strcontains(google_iam_workload_identity_pool_provider.github.attribute_condition, "assertion.ref == 'refs/heads/main'") &&
      google_service_account_iam_member.impersonate.role == "roles/iam.workloadIdentityUser" &&
      one(google_project_iam_custom_role.probe.permissions) == "resourcemanager.projects.get"
    )
    error_message = "Trust or access scope changed."
  }
}
run "isolated_production" {
  command = plan
  variables { stage = "prod" }
  assert {
    condition     = output.expected_subject == "repo:example@123/demo@456:environment:gcp-prod"
    error_message = "Production needs its own subject."
  }
}
run "legacy_opt_in" {
  command = plan
  variables {
    github = { repository = "example/demo", owner_id = "123", repository_id = "456", format = "legacy" }
  }
  assert {
    condition     = output.expected_subject == "repo:example/demo:environment:gcp-dev"
    error_message = "Unexpected legacy subject."
  }
}
