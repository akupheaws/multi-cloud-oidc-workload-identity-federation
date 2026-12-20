# Enterprise Multi-Cloud Workload Identity Federation Using GitHub Actions and OpenID Connect (OIDC)

[![Federation controls](https://github.com/akupheaws/multi-cloud-oidc-workload-identity-federation/actions/workflows/security-validation.yml/badge.svg)](https://github.com/akupheaws/multi-cloud-oidc-workload-identity-federation/actions/workflows/security-validation.yml)

**Dieudonne Akuphe · Cloud Security Engineering**

How can a GitHub Actions job prove it belongs to a particular repository and deployment environment without storing a cloud key? This reference implementation uses GitHub as the OIDC issuer. Each cloud independently decides whether to accept the job's signed identity, then authorizes a small read operation.

![GitHub Actions federation across three clouds](architecture/federation.png)

[Zoomable vector diagram](architecture/federation.svg) · [High-resolution PNG](architecture/federation.png) · [Architecture notes and icon sources](architecture/README.md)

## Pick a cloud

Each row is an independent Terraform root and a manual workflow. Start with one development environment. There is no cross-cloud credential broker.

| Cloud | Authentication | Authorization check | Implementation |
|---|---|---|---|
| [AWS](articles/aws.md) | IAM OIDC provider → STS role session | Read a single SSM parameter | [Terraform](terraform/aws/main.tf) · [Workflow](.github/workflows/aws-oidc.yml) |
| [Azure](articles/azure.md) | Entra federated credential → user-assigned managed identity | Read the dedicated resource group | [Terraform](terraform/azure/main.tf) · [Workflow](.github/workflows/azure-oidc.yml) |
| [Google Cloud](articles/gcp.md) | Workload Identity Federation → service account impersonation | Read project metadata | [Terraform](terraform/gcp/main.tf) · [Workflow](.github/workflows/gcp-oidc.yml) |

**Start here** · [Deployment guide](docs/deploy.md) · [Threat model, negative tests and recovery](SECURITY.md) · [Design comparison](articles/comparison.md) · [Publishing kit](articles/README.md)

## What the checks establish

| Evidence | Result | Limits |
|---|---|---|
| [GitHub-issued token diagnostic](https://github.com/akupheaws/multi-cloud-oidc-workload-identity-federation/actions/runs/50673318171) | Confirmed the immutable subject format on main | Non-cloud audience, branch context only. The diagnostic decodes claims and does not verify signatures. |
| [Federation controls](https://github.com/akupheaws/multi-cloud-oidc-workload-identity-federation/actions/runs/50673783092) | Actionlint, 9 workflow tests, Terraform formatting, validation and 16 test cases passed | Provider plans use mocks. No cloud credentials required. |
| Cloud login, positive reads and denial drills | Implemented probes and documented drills | No live cloud account tests or deployment claimed. |

## The trust boundary

The [shared module](terraform/modules/subject/main.tf) derives six possible subjects from cloud and stage. For example, the expected development subject for AWS in this repository is

```text
repo:akupheaws@198285965/multi-cloud-oidc-workload-identity-federation@1504780020:environment:aws-dev
```

An environment replaces the branch segment in this subject. **Configure GitHub environment branch restrictions and reviewers before granting cloud trust.** The AWS and Azure configurations match the environment subject. Another workflow approved for that environment can request a matching token. Google Cloud also checks the workflow file, event, branch and numeric IDs.

![Authentication and authorization sequence](architecture/authentication-sequence.png)

## Reproduce the checks

Use Bash, Python 3, curl, tar, sha256sum and Terraform 1.12.2 on Linux x86-64. The first run downloads actionlint and locked providers. No apply occurs.

```bash
set -euo pipefail
bash scripts/lint.sh
python3 -m unittest discover -s tests -v
terraform fmt -check -recursive terraform
for root in modules/subject aws azure gcp; do
  terraform -chdir="terraform/$root" init -backend=false -lockfile=readonly
  terraform -chdir="terraform/$root" validate
  terraform -chdir="terraform/$root" test
done
```

[Editable five-page Lucidchart document](https://lucid.app/lucidchart/1e2d3e07-c3ed-4228-bb3e-8e132d75b9f1/edit) requires document access. [PNG exports](architecture) are available in this repository.
