# How I Bound Google Cloud Access to One GitHub Actions Workflow

*Dieudonne Akuphe · Workload identity federation, part 3*

Suppose two workflows run in the same GitHub repository on main and both reference the same deployment environment. One runs a carefully reviewed identity check. The other does unrelated maintenance. A trust rule that examines only the default environment subject cannot distinguish them.

For the Google Cloud implementation, I wanted a reviewer to be able to point to the exact file allowed to request access.

![The Google Cloud workload identity pool and service account path](../architecture/gcp-oidc.png)

## Put the file name in the trust decision

I created a dedicated workload identity pool and OIDC provider in Terraform. The provider uses a Common Expression Language condition that requires six matches. The numeric owner and repository IDs identify the source. The subject identifies the expected environment. The remaining conditions constrain the execution context.

```text
assertion.ref == 'refs/heads/main'
assertion.event_name == 'workflow_dispatch'
assertion.workflow_ref == '<owner>/<repo>/.github/workflows/gcp-oidc.yml@refs/heads/main'
```

These are three excerpts from a single AND condition. A workflow rename now requires a coordinated trust policy update. That is an operational cost I accept for being able to review the permitted file explicitly. A path is still mutable, so protecting changes to main remains essential.

## Keep the principal short

A second design choice was how to represent the caller inside the pool. Repository names, owner IDs and environment names can make a full GitHub subject long. I used a compact mapping.

```text
google.subject = assertion.repository_id + ':' + assertion.environment
```

The provider still checks the complete incoming subject. The service account grants Workload Identity User to the single mapped principal. That distinction matters because a principal is scoped to the pool. A second provider in the pool could map another identity to the same value. I keep the pool dedicated and treat permission to add providers as privileged access.

## Ask for one project read

The service account's custom project role grants resourcemanager.projects.get. The workflow requests a ten-minute access token, disables credential-file creation and passes the token only to a small HTTPS request step. That step checks the response against the expected project ID.

A rejection during exchange sends me to the audience and provider conditions. An impersonation error sends me to the service account binding. An HTTP permission error after impersonation sends me to the project role.

I verified the generated configuration with Terraform mocks and checked GitHub's live subject format. The cloud-side test I would prioritize is a dispatch from a different file in an isolated lab. Even with the right repository and environment, the exchange should fail.

[Explore the provider condition](https://github.com/akupheaws/multi-cloud-oidc-workload-identity-federation/blob/main/terraform/gcp/main.tf) · [Google Cloud guidance for deployment pipelines](https://cloud.google.com/iam/docs/workload-identity-federation-with-deployment-pipelines)
