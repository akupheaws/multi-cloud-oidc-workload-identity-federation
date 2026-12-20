# Security model and operator runbook

The trust chain starts with maintainers who can change workflow code, approve deployments or modify cloud IAM. A compromised administrator can change the boundary itself. Separate those responsibilities, audit changes and use short-lived bootstrap sessions. Never include tokens, plan files, state or credential outputs in public issues.

## Review before granting access

| Risk | Implemented control | Operator responsibility |
|---|---|---|
| A similarly named repository obtains credentials | Exact subject with numeric IDs by default | Recheck IDs after transfers or template changes. Legacy subjects permit name reuse. |
| An unreviewed workflow targets production | Manual checks restricted to main and named environments | Require branch rules and reviewers. AWS and Azure trust any qualifying job in that environment. |
| A compromised action reads a token | Commit-pinned actions, no source checkout in cloud jobs, job-scoped token permission | Review pinned code and updates. Every step in a privileged job can request a token. |
| A workload crosses stages | Separate subjects and identities | Isolate state, accounts and reviewers. Prevent duplicate trust grants and inherited excess roles. |
| A new Google provider maps the same principal | Dedicated pool and exact mapped subject | Restrict pool administration and prohibit extra providers. |
| A temporary token leaks | Short AWS and Google session requests | Avoid debug logging and persistent runners. Azure token lifetime follows platform policy. |

## Validation matrix

Run the following only in a disposable development setup. Change one condition at a time, keep the original settings and restore immediately. Use temporary test workflows only in a separate sandbox repository with its own trust. Never weaken a production rule to prove a denial.

| Test | Expected decision |
|---|---|
| Run from main, approve environment and supply correct variables | AWS matches account and reads federation-ok. Azure matches subscription and group. Google verifies projectId. |
| Select a non-main ref | Job skips before authentication. This tests workflow logic only. |
| Attempt an unapproved deployment | Job waits or is rejected before requesting credentials. |
| Use a separate untrusted sandbox environment with the same destination identifiers | Token exchange denied because the subject changes. |
| Request a different test audience | Federation denied. Verify failure at the identity provider. |
| Use a different Google workflow path with otherwise matching claims | Provider condition rejects exchange. |
| Retain correct identity and request a second, existing out-of-scope test resource | Resource read denied assuming no other grants. Use a second parameter, resource group or project. A missing resource alone is inconclusive. |

## Diagnose by phase

1. **No job or missing variables.** Verify the selected ref, dispatch input, approval and environment name. Compare variable names against Terraform outputs.
2. **Exchange denied.** Compare issuer, audience and exact subject including case and numeric IDs. Check AWS provider client IDs, Azure federated credential propagation or Google's full provider name with project number. Google also checks event and workflow path. Re-run after propagation before changing a policy.
3. **Exchange succeeds but access fails.** Check SSM ARN and region, Azure Reader scope and principal ID, or Google service account impersonation and custom role binding. Check organization-level denies. Avoid granting admin roles to diagnose reads.
4. **Locate evidence.** Correlate GitHub run IDs with AWS CloudTrail AssumeRoleWithWebIdentity session names. Review Microsoft Entra workload sign-in logs and Azure Activity Log for configuration changes. Activity Log does not capture every read. In Google Cloud, inspect STS, IAM Credentials and Resource Manager audit events. Enable required Data Access logs before testing.

## Containment and retirement

Cancel affected runs and block new approvals. Disable the specific trust grant, remove resource permissions and review already issued sessions until expiry. Preserve run IDs, timestamps and relevant cloud audit events. Investigate workflow, environment, provider and IAM changes before restoring trust.

For retirement, review a destroy plan for each isolated state using `terraform plan -destroy -var-file=lab.tfvars` in its root. Check for unrelated resources in Azure's group. Google pools and roles can retain deleted names during recovery periods. An AWS state owning a protected shared provider will reject a full destroy. Transfer provider ownership to a dedicated managed state under change control first, or retain that state. Never delete an account-wide provider as routine cleanup. After approved teardown remove obsolete environment variables and environments.
