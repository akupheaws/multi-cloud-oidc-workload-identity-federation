variable "region" { default = "us-east-1" }
variable "account_id" {
  type = string
  validation {
    condition     = can(regex("^[0-9]{12}$", var.account_id))
    error_message = "Use a 12-digit AWS account ID."
  }
}
variable "create_provider" {
  type    = bool
  default = false
}
provider "aws" {
  region              = var.region
  allowed_account_ids = [var.account_id]
}
locals {
  host         = "token.actions.githubusercontent.com"
  audience     = "sts.amazonaws.com"
  provider_arn = "arn:aws:iam::${var.account_id}:oidc-provider/${local.host}"
  name         = "gha-${var.github.repository_id}-${var.stage}"
}
resource "aws_iam_openid_connect_provider" "github" {
  count          = var.create_provider ? 1 : 0
  url            = module.identity.issuer
  client_id_list = [local.audience]
  lifecycle { prevent_destroy = true }
}
data "aws_iam_openid_connect_provider" "existing" {
  count = var.create_provider ? 0 : 1
  arn   = local.provider_arn
  lifecycle {
    postcondition {
      condition     = contains(self.client_id_list, local.audience)
      error_message = "Existing provider must accept sts.amazonaws.com."
    }
  }
}
resource "aws_iam_role" "probe" {
  name                 = local.name
  max_session_duration = 3600
  assume_role_policy = jsonencode({
    Version = "2012-10-17"
    Statement = [{
      Effect    = "Allow"
      Action    = "sts:AssumeRoleWithWebIdentity"
      Principal = { Federated = local.provider_arn }
      Condition = { StringEquals = {
        "${local.host}:aud" = local.audience
        "${local.host}:sub" = module.identity.subject
      } }
    }]
  })
  depends_on = [aws_iam_openid_connect_provider.github, data.aws_iam_openid_connect_provider.existing]
}
resource "aws_ssm_parameter" "probe" {
  name  = "/oidc/${local.name}"
  type  = "String"
  value = "federation-ok"
}
resource "aws_iam_role_policy" "read" {
  role = aws_iam_role.probe.id
  policy = jsonencode({
    Version = "2012-10-17"
    Statement = [{
      Effect   = "Allow"
      Action   = "ssm:GetParameter"
      Resource = "arn:aws:ssm:${var.region}:${var.account_id}:parameter${aws_ssm_parameter.probe.name}"
    }]
  })
}
output "variables" {
  value = { AWS_ROLE_ARN = aws_iam_role.probe.arn, AWS_REGION = var.region, AWS_PARAMETER = aws_ssm_parameter.probe.name, AWS_ACCOUNT_ID = var.account_id }
}
