# Terraform GitHub Actions

The workflow validates pull requests, plans changes on pushes to `main`, and
supports a manually triggered plan or apply. Apply runs only from `main` and
uses the `production` GitHub environment; configure required reviewers for that
environment before enabling applies.

## One-time setup

1. Create an Azure Storage account and private blob container for Terraform
   state, and enable blob versioning. Assign `Storage Blob Data Contributor` on
   the container to both the GitHub workflow identity and the identity that
   performs the one-time local state migration. This is a blob data-plane role;
   management-plane roles such as `Contributor` alone do not grant blob access.
   The workflow identity also needs the Azure RBAC permissions required to read
   and manage the resources in this configuration.
2. Configure an Entra ID application/service principal with a federated
   credential for this repository's `main` branch:
   `repo:OWNER/REPOSITORY:ref:refs/heads/main`, using audience
   `api://AzureADTokenExchange`. Do not add a client secret.
3. Add these repository variables: `AZURE_CLIENT_ID`, `AZURE_TENANT_ID`,
   `AZURE_SUBSCRIPTION_ID`, `TF_KEY_VAULT_NAME`, `TF_BACKEND_RESOURCE_GROUP`,
   `TF_BACKEND_STORAGE_ACCOUNT`, `TF_BACKEND_CONTAINER`, and `TF_BACKEND_KEY`.
   Set `TF_ADMIN_PASSWORD` as a repository secret.
4. Configure the `production` environment with required reviewers.

The remote backend must be provisioned before the workflow runs. The existing
Terraform state is local and is ignored by Git; migrate that state into the
configured blob container before the first GitHub Actions plan, or the plan
will treat existing infrastructure as unmanaged. From the existing working
directory, sign in with `az login`, then run `terraform init -migrate-state`
with the same four `-backend-config` values used by the workflow and
`-backend-config="use_oidc=false"` to use Azure CLI authentication for this
one-time local migration. The signed-in identity must have the blob data role
above; for example, an administrator can assign it at container scope with:

```shell
az role assignment create \
  --assignee-object-id <migration-identity-object-id> \
  --assignee-principal-type User \
  --role "Storage Blob Data Contributor" \
  --scope "/subscriptions/<subscription-id>/resourceGroups/<resource-group>/providers/Microsoft.Storage/storageAccounts/<storage-account>/blobServices/default/containers/<container>"
```

Use `ServicePrincipal` for `--assignee-principal-type` if that is the identity
used to sign in. Allow time for the role assignment to propagate, then retry
the migration. Verify the migrated state with
`terraform state list` before running the workflow.

Manually run **Terraform** from `main` and choose **plan** to inspect changes.
Choose **apply** to generate a fresh plan, then apply that exact plan only after
the `production` environment approval. The binary plan artifact can contain
sensitive values and is retained for one day.
