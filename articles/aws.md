# Why I Made GitHub Actions Read One AWS Parameter After Login

*Dieudonne Akuphe · Workload identity federation, part 1*

An AWS account number is a tempting finish line for an OIDC demo. Run `aws sts get-caller-identity`, see the expected account and declare success. But that call needs no explicit permission. It tells me who the caller is and leaves my most important policy question unanswered. Can the job do precisely the work I intended?

I built a small test around a Systems Manager parameter with the harmless value `federation-ok`. It gave me a reason to design two separate policies and a way to tell which one is failing.

![GitHub Actions, AWS STS, IAM and Parameter Store](../architecture/aws-oidc.png)

## Start with the job's identity

I first ran a GitHub Actions diagnostic with a non-cloud audience. The job inspected a short-lived token in memory and confirmed that this repository uses a subject containing the numeric owner and repository IDs. No raw token went into the logs.

That detail changes the Terraform. A policy copied from an older example might contain only the owner and repository names. An exact comparison would fail for this repository. I built the subject in a shared module and made the older format an explicit option.

There is another subtlety. The diagnostic ran on main without an environment. The AWS development job uses an environment, so the expected subject ends in `:environment:aws-dev`. The branch is absent from that string. I treat environment deployment rules and review of workflow changes as part of the AWS access boundary.

## Give the role two small policies

The role trusts the account's GitHub OIDC provider for AssumeRoleWithWebIdentity. Inside the trust policy, both comparisons must pass.

```hcl
StringEquals = {
  "${local.host}:aud" = "sts.amazonaws.com"
  "${local.host}:sub" = module.identity.subject
}
```

The second policy grants ssm:GetParameter on one ARN. The workflow requests a 15-minute session, checks the account and compares the parameter value without printing it. I include the GitHub run ID and attempt number in the session name so an investigator can trace a CloudTrail event back to a particular retry.

## The test I would use before expanding access

In an isolated lab, I would keep the same role and change the target to a second existing parameter. The exchange should still succeed and the read should fail. If the second read succeeds, I would examine all attached policies before adding any new permissions.

I verified GitHub issuance and the Terraform mock plans. The two-parameter test remains a live AWS acceptance check. Keeping those results separate makes it clear what another engineer can reproduce without an AWS account.

[Review the AWS Terraform](https://github.com/akupheaws/multi-cloud-oidc-workload-identity-federation/tree/main/terraform/aws) · [AWS guidance on GitHub OIDC](https://docs.aws.amazon.com/IAM/latest/UserGuide/id_roles_create_for-idp_oidc.html)
