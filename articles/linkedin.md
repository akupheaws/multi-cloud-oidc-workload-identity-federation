# AWS

What does a successful AWS login actually prove?

I built a GitHub Actions workflow that requests a 15-minute role session through OIDC and reads one Systems Manager parameter. The second step checks the permission I care about. The session name also gives the security team a link back to the GitHub run.

I documented the trust policy, the exact parameter scope and a denial test for a second parameter.

https://github.com/akupheaws/multi-cloud-oidc-workload-identity-federation/tree/main/terraform/aws

#AWS #CloudSecurity #GitHubActions #Terraform #OIDC

# Azure

A workflow's access can change even when its code stays untouched. Move another workload into a resource group covered by Reader and that identity gains visibility into it.

In my Azure OIDC project, I isolated a user-assigned managed identity in a dedicated group and separated Microsoft Entra token exchange from Azure RBAC. The workflow checks both the subscription and the resource group.

https://github.com/akupheaws/multi-cloud-oidc-workload-identity-federation/tree/main/terraform/azure

#MicrosoftAzure #EntraID #CloudSecurity #DevSecOps #Terraform

# Google Cloud

Can two GitHub workflows share a repository and environment while only one is trusted by Google Cloud?

I built a Terraform configuration that checks six OIDC claims, including the workflow path. A single mapped principal can impersonate a service account with one project metadata permission.

One useful consequence is that renaming the workflow now requires an explicit trust review.

https://github.com/akupheaws/multi-cloud-oidc-workload-identity-federation/tree/main/terraform/gcp

#GoogleCloud #IAM #GitHubActions #WorkloadIdentity #CloudSecurity

# Multi-cloud

I built one GitHub Actions OIDC project across AWS, Azure and Google Cloud. The detail that changed my design was how GitHub represents an environment in the token subject. Once an environment is present, the branch drops out of the default subject.

My architecture shows where each cloud checks identity, what the job can read and where GitHub deployment protections matter. The repository includes a live GitHub claim check, 25 automated test cases and a runbook for cloud verification.

https://github.com/akupheaws/multi-cloud-oidc-workload-identity-federation

#MultiCloud #CloudSecurity #OIDC #Terraform #DevSecOps
