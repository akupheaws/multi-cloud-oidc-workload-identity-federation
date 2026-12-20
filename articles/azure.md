# How an Empty Azure Resource Group Became Part of My GitHub Actions Security Design

*Dieudonne Akuphe · Workload identity federation, part 2*

Imagine approving a workflow that can read an Azure resource group. A month later, someone moves a production workload into that group. The workflow file stays the same. Its effective access changes.

That possibility shaped my Azure implementation. I put the user-assigned managed identity in a dedicated resource group, assigned Reader at that group and chose a single operation for the workflow to verify.

![Microsoft Entra ID, managed identity and resource group](../architecture/azure-oidc.png)

## What the federated credential actually decides

I used Terraform to attach a federated identity credential to the managed identity. It compares three values from GitHub.

- The issuer is https://token.actions.githubusercontent.com.
- The audience is `api://AzureADTokenExchange`.
- The subject identifies the repository and its Azure deployment environment.

The workflow passes a client ID, tenant ID and subscription ID to azure/login. These are identifiers. The job gets its proof of identity from GitHub at runtime. There is no client secret to rotate in repository settings.

One easy mistake is to mix up the managed identity's identifiers. I supply its **client ID** to azure/login. Terraform assigns Reader to its **principal ID**. Using the wrong value can send an investigation into the federation settings when the failure is actually in role assignment.

## Make the scope visible

After login, the workflow checks the selected subscription and asks Azure Resource Manager for the group.

```bash
az account show --query id -o tsv
az group show -n "$AZURE_GROUP" --query name -o tsv
```

The workflow compares both responses with the configured values. A successful result demonstrates a management-plane read. Reader also grants visibility into resources placed under that scope. I would inventory the group regularly and review inherited assignments at its parent scopes. For an application needing only one operation, a custom role is worth evaluating.

## Investigate the right layer

If Entra rejects the assertion, I would check the exact subject, tenant and audience, then allow for propagation. If login succeeds and the group lookup fails, I would check subscription selection, principal ID and role scope. Entra sign-in records and Azure Activity Log configuration events answer different questions. Activity Log alone cannot establish every read.

The repository contains passing Terraform mock tests and a real GitHub claim-format check. Azure token exchange and the out-of-scope group denial require a configured subscription. Those are the acceptance criteria I would use before promoting this design.

[Read the Azure implementation](https://github.com/akupheaws/multi-cloud-oidc-workload-identity-federation/tree/main/terraform/azure) · [Microsoft guidance on workload identity federation](https://learn.microsoft.com/en-us/entra/workload-id/workload-identity-federation)
