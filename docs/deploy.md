# Deploy one trust relationship at a time

Use a sandbox you control. The workflows perform reads, while Terraform creates IAM and test resources. Review cloud pricing, logging costs and organizational policy first. Bootstrap from an authorized administrator session on a trusted workstation. The runtime identities lack infrastructure administration rights.

## 1. Identify the repository

Run from the checkout using GitHub CLI and jq. For a fork, use its own repository and IDs.

```bash
gh repo view --json nameWithOwner
gh api 'repos/{owner}/{repo}' --jq '[.full_name, .owner.id, .id]'
gh workflow run inspect.yml --ref main
```

Check the Actions run for the subject format. The diagnostic recognizes the standard immutable and legacy templates on main. If your organization customizes claims, stop and reconcile the template with the shared module before applying. Never copy a JWT into a public decoder.

## 2. Protect the environment first

In Settings → Environments, create the exact target below. Choose selected branches and tags, add only the branch main, require independent reviewers and prevent self-review for production. Disable administrator bypass where supported. Protect main with mandatory reviews, status checks and review ownership for workflows and Terraform. Confirm the rules are enforced on your GitHub plan. If unavailable, keep production trust disabled.

| Root | Development | Production | Audience |
|---|---|---|---|
| aws | aws-dev | aws-prod | sts.amazonaws.com |
| azure | azure-dev | azure-prod | api://AzureADTokenExchange |
| gcp | gcp-dev | gcp-prod | https://iam.googleapis.com/ followed by the provider resource name |

Use separate cloud accounts, subscriptions or projects for production. Use a distinct encrypted, locked remote state per cloud and stage for team use. The supplied roots default to local state for disposable labs. Never change stage in a working directory with an existing state. Use a fresh checkout and isolated state for each stage.

## 3. Supply inputs

Create an ignored file named lab.tfvars inside the chosen root. Replace the example IDs for your repository. Use format = "legacy" only if confirmed by inspection.

```hcl
github = {
  repository    = "akupheaws/multi-cloud-oidc-workload-identity-federation"
  owner_id      = "198285965"
  repository_id = "1504780020"
  format        = "immutable"
}
stage = "dev"
```

Append just the matching block.

### AWS

Use AWS IAM Identity Center or another temporary session. Verify with `aws sts get-caller-identity`. The bootstrap operator manages IAM roles, inline policies and a test SSM String parameter. Inspect the account-wide GitHub OIDC provider and ensure its client IDs include sts.amazonaws.com. Only the designated owning state should create a missing provider. It needs permission to manage the provider.

```hcl
account_id      = "123456789012"
region          = "us-east-1"
create_provider = false
```

If missing, set create_provider to true in the owning state and keep it true there. Reuse the provider from other states. This example targets the commercial AWS partition.

### Azure

Run `az login` and `az account set --subscription <id>`. Verify with `az account show`. Ensure Microsoft.ManagedIdentity is registered and resource group and authorization APIs are available. Automatic provider registration is disabled. The bootstrap operator needs resource group, managed identity and federated credential management plus role assignment rights.

```hcl
subscription_id = "11111111-1111-1111-1111-111111111111"
tenant_id       = "22222222-2222-2222-2222-222222222222"
location        = "eastus"
```

### Google Cloud

Use Application Default Credentials via `gcloud auth application-default login`. Enable iam.googleapis.com, iamcredentials.googleapis.com, sts.googleapis.com and cloudresourcemanager.googleapis.com in the project. The bootstrap operator manages workload identity pools, service accounts, custom roles and the corresponding IAM bindings. Reserve the pool for this single provider.

```hcl
project_id = "example-oidc-sandbox"
```

## 4. Review and apply

Run these commands from the repository root in one Bash session. Set cloud to aws, azure or gcp. Keep the plan outside version control.

```bash
set -euo pipefail
cloud=aws
root="terraform/$cloud"
plan_dir=$(mktemp -d)
terraform -chdir="$root" init -lockfile=readonly
terraform -chdir="$root" plan -var-file=lab.tfvars -out="$plan_dir/review"
terraform -chdir="$root" show "$plan_dir/review"
```

Confirm exact issuer, audience, environment subject, destination account and scope. Stop on any unexpected replacement or permission. Apply the reviewed plan and inspect outputs.

```bash
terraform -chdir="$root" apply "$plan_dir/review"
terraform -chdir="$root" output -raw expected_subject
env_name=$(terraform -chdir="$root" output -raw github_environment)
gh api "repos/{owner}/{repo}/environments/$env_name"
terraform -chdir="$root" output -json variables | jq .
```

## 5. Configure and run

Verify environment protections and repository destination again. The following command replaces matching environment variables. The outputs contain identifiers only. Keep credentials out of GitHub.

```bash
terraform -chdir="$root" output -json variables |
  jq -r 'to_entries[] | [.key,.value] | @tsv' |
  while IFS=$'\t' read -r key value; do
    gh variable set "$key" --env "$env_name" --body "$value"
  done
gh workflow run "$cloud-oidc.yml" --ref main -f stage="${env_name##*-}"
gh run list --workflow "$cloud-oidc.yml" --limit 3
```

Approve only the intended run. Use `gh run watch RUN_ID --exit-status` and compare the summary to the [expected results](../SECURITY.md). Record run ID, commit, UTC time, cloud identity, target, decision and audit event reference. Remove the temporary plan securely after review. Repeat in a separate state for each additional target.
