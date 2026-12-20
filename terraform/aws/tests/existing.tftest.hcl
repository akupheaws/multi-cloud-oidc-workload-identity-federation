mock_provider "aws" {
  mock_data "aws_iam_openid_connect_provider" {
    defaults = { client_id_list = ["sts.amazonaws.com"] }
  }
}
variables {
  github     = { repository = "example/demo", owner_id = "123", repository_id = "456" }
  stage      = "dev"
  account_id = "123456789012"
}
run "reuse_provider" {
  command = plan
  assert {
    condition     = length(aws_iam_openid_connect_provider.github) == 0
    error_message = "Do not duplicate the account-wide provider."
  }
}
run "reject_incompatible_audience" {
  command = plan
  override_data {
    target = data.aws_iam_openid_connect_provider.existing[0]
    values = { client_id_list = ["wrong.example"] }
  }
  expect_failures = [data.aws_iam_openid_connect_provider.existing]
}
