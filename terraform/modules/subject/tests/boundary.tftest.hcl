variables {
  github = { repository = "example/demo", owner_id = "123", repository_id = "456" }
  cloud  = "aws"
  stage  = "dev"
}
run "reject_wildcard" {
  command = plan
  variables {
    github = { repository = "example/*", owner_id = "123", repository_id = "456" }
  }
  expect_failures = [var.github]
}
run "reject_wrong_format" {
  command = plan
  variables {
    github = { repository = "example/demo", owner_id = "123", repository_id = "456", format = "custom" }
  }
  expect_failures = [var.github]
}
run "reject_environment_injection" {
  command = plan
  variables { stage = "prod:ref:refs/heads/main" }
  expect_failures = [var.stage]
}
run "reject_missing_owner" {
  command = plan
  variables {
    github = { repository = "example/demo", owner_id = "", repository_id = "456" }
  }
  expect_failures = [var.github]
}
run "reject_unsupported_cloud" {
  command = plan
  variables { cloud = "other" }
  expect_failures = [var.cloud]
}
