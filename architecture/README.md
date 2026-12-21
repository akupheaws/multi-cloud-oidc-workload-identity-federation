# Architecture atlas

[Full-resolution overview](federation.png) · [SVG](federation.svg) · [Editable overview](https://lucid.app/lucidchart/54a3ac5b-db84-4d01-ab30-1b11ceb0b291/edit) · [Original five-page reference](https://lucid.app/lucidchart/1e2d3e07-c3ed-4228-bb3e-8e132d75b9f1/edit)

The three horizontal paths are alternatives. The job selects one cloud and requests its own audience-specific ID token. Each arrow follows the logical exchange or authorization path. Temporary credentials return to the runner, which makes the API call. The [sequence diagram](authentication-sequence.png) shows both directions. GitHub branch and reviewer controls are deployment prerequisites. The example AWS and Azure locations are configurable. IAM trust is independent of the regional test parameter, and Entra ID belongs to the tenant.

| Detail | Question |
|---|---|
| [Combined view](multi-cloud-oidc.png) | Where do the workflow paths diverge? |
| [AWS](aws-oidc.png) | Which role can read the parameter? |
| [Azure](azure-oidc.png) | Where is Reader assigned? |
| [Google Cloud](gcp-oidc.png) | Which principal can impersonate the service account? |

The overview uses [AWS architecture assets](https://aws.amazon.com/architecture/icons/) from the July 2026 package, [Azure v25](https://learn.microsoft.com/azure/architecture/icons/) and [Microsoft Entra ID](https://learn.microsoft.com/entra/architecture/architecture-icons). [Google Cloud](https://cloud.google.com/icons) uses Security Identity and Management Tools category icons plus the IAM symbol from Google's legacy service collection. Brand marks are from [Iconify Logos](https://icon-sets.iconify.design/logos/). The editable Lucidchart overview uses native symbols and simplified cloud labels. The original five pages use Lucid's native symbol libraries. All marks belong to their respective owners.
