mock_provider "aws" {}
variables {
  github          = { repository = "example/demo", owner_id = "123", repository_id = "456" }
  stage           = "dev"
  account_id      = "123456789012"
  create_provider = true
}
run "restricted_dev" {
  command = plan
  assert {
    condition = (
      output.expected_subject == "repo:example@123/demo@456:environment:aws-dev" &&
      jsondecode(aws_iam_role.probe.assume_role_policy).Statement[0].Condition.StringEquals["token.actions.githubusercontent.com:aud"] == "sts.amazonaws.com" &&
      jsondecode(aws_iam_role.probe.assume_role_policy).Statement[0].Condition.StringEquals["token.actions.githubusercontent.com:sub"] == output.expected_subject &&
      jsondecode(aws_iam_role_policy.read.policy).Statement[0].Action == "ssm:GetParameter" &&
      jsondecode(aws_iam_role_policy.read.policy).Statement[0].Resource == "arn:aws:ssm:us-east-1:123456789012:parameter/oidc/gha-456-dev"
    )
    error_message = "Trust or access scope changed."
  }
}
run "isolated_production" {
  command = plan
  variables { stage = "prod" }
  assert {
    condition     = output.expected_subject == "repo:example@123/demo@456:environment:aws-prod"
    error_message = "Production needs its own subject."
  }
}
run "legacy_opt_in" {
  command = plan
  variables {
    github = { repository = "example/demo", owner_id = "123", repository_id = "456", format = "legacy" }
  }
  assert {
    condition     = output.expected_subject == "repo:example/demo:environment:aws-dev"
    error_message = "Unexpected legacy subject."
  }
}
