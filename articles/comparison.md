# One GitHub Identity, Three Cloud Trust Models

*Dieudonne Akuphe · Workload identity federation, part 4*

I started this project with a simple question. If a GitHub Actions job can obtain a signed token, how much of my access policy can travel unchanged from AWS to Azure to Google Cloud?

The first useful answer came from a GitHub run before I connected a single cloud account. I requested a token with a non-cloud audience and checked its claims in memory. The repository's subject included numeric owner and repository IDs. That finding changed the input to all three Terraform implementations.

![Three independent trust paths from GitHub Actions](../architecture/federation.png)

## What I shared

One Terraform module builds the expected subject from a repository, cloud and stage. Each cloud has a development and a production environment. Each manual workflow grants the verification job permission to request an ID token. None of the three jobs checks out the repository or runs a build script.

I kept build work out of these jobs because a step in a job with token permission can request its own token. Minimizing the number of steps makes the privileged code easier to review.

## What stayed different

**AWS** uses a role trust policy to match the audience and environment subject. A separate permission policy allows a single Parameter Store read. The session name includes the run ID, which gives an investigator a practical link back to GitHub.

**Azure** uses a federated identity credential on a user-assigned managed identity. Reader applies to a dedicated resource group. Of the three examples, this one needs the most attention to what other resources might later enter the scope.

**Google Cloud** checks six claims, including the workflow path and event. A mapped principal can impersonate a service account, and a custom role lets that service account read project metadata. The extra checks mean that even a workflow rename becomes an IAM change.

![From signed GitHub assertion to a resource read](../architecture/authentication-sequence.png)

## The branch rule that is easy to miss

When the job names an environment, the standard subject records the environment in place of the branch. A requirement to run from main therefore needs an enforcement point outside that subject.

I put a main-branch check in each workflow and documented deployment branch restrictions and independent approvals as setup requirements. Google Cloud also checks the ref in its provider condition. In the AWS and Azure examples, another approved job using the same environment could satisfy the same trust rule. That is why a review limited to cloud IAM would miss part of the design.

## Where the evidence ends

The [GitHub issuance check](https://github.com/akupheaws/multi-cloud-oidc-workload-identity-federation/actions/runs/50673318171) confirmed the subject format on main. The [validation run](https://github.com/akupheaws/multi-cloud-oidc-workload-identity-federation/actions/runs/50673783092) passed nine workflow tests and sixteen Terraform cases. Those checks cover the configuration and its assumptions. A live cloud acceptance test must still demonstrate both the intended read and a denied request outside the permitted scope.

My main takeaway is a question I now ask at the start of an identity review. If a second workflow used the same environment tomorrow, which control would stop it?

[Source code and deployment guide](https://github.com/akupheaws/multi-cloud-oidc-workload-identity-federation) · [GitHub OIDC claims reference](https://docs.github.com/en/actions/reference/security/oidc)
