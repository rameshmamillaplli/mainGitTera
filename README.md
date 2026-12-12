# mainGitTera - Azure Terraform CI/CD

This repository uses Terraform with the AzureRM 5.8.0 provider and GitHub Actions.

## Workflow behaviour

- **Pull request to main:** checks formatting, initializes Terraform without a backend or Azure credentials, and validates configuration.
- **Push to main:** authenticates to Azure with GitHub OIDC and creates a Terraform plan against the remote state. It never applies automatically.
- **Manual apply:** from the `main` branch, choose **Actions → Terraform CI-CD → Run workflow → apply**, and enter `APPLY` in the confirmation field. The plan is generated first; the apply job then waits for approval in the protected `production` environment and applies that exact saved plan.
- **Drift check:** the separate scheduled workflow runs a plan and reports drift; it does not apply changes.

## One-time Azure and GitHub setup

### 1. Provision a dedicated remote-state backend

Create an Azure Storage account and private blob container dedicated to Terraform state. Keep this backend separate from resources managed by this Terraform configuration. Enable blob versioning and, where appropriate, soft delete. Do not use the application storage account created by `main.tf` as the state backend.

The GitHub OIDC service principal needs:
- **Storage Blob Data Contributor** on the state container (or a narrowly scoped parent scope).
- Only the Azure resource permissions needed to read and manage the resources in this Terraform project.

The backend uses Entra ID data-plane authentication (`use_azuread_auth=true`); avoid storage account keys.

### 2. Configure GitHub repository variables and secret

In **Settings → Secrets and variables → Actions**, add these repository variables:

| Variable | Value |
|---|---|
| `AZURE_CLIENT_ID` | Entra application/service-principal client ID |
| `AZURE_TENANT_ID` | Entra tenant ID |
| `AZURE_SUBSCRIPTION_ID` | Azure subscription ID |
| `TF_KEY_VAULT_NAME` | Value for Terraform variable `key_vault_name` |
| `TF_BACKEND_RESOURCE_GROUP` | Resource group containing the state storage account |
| `TF_BACKEND_STORAGE_ACCOUNT` | Dedicated state storage account name |
| `TF_BACKEND_CONTAINER` | Private state container name |
| `TF_BACKEND_KEY` | State blob key, for example `mainGitTera.tfstate` |

Add this repository secret:

| Secret | Value |
|---|---|
| `TF_ADMIN_PASSWORD` | Password for the Windows VM administrator |

Never commit `terraform.tfvars`, passwords, client secrets, state files, or saved plan files.

### 3. Configure Azure federated credentials

Create federated credentials for the GitHub Actions identity. Use:

- Issuer: `https://token.actions.githubusercontent.com`
- Audience: `api://AzureADTokenExchange`
- Subject for main-branch plan jobs: `repo:rameshmamillaplli/mainGitTera:ref:refs/heads/main`
- Subject for the protected apply job: `repo:rameshmamillaplli/mainGitTera:environment:production`

These are two different subjects; configure both federated credentials on the identity used by the workflows. If your GitHub repository has customized OIDC subject claims, use the exact subject format shown by GitHub.

### 4. Protect the production environment

In **Settings → Environments**, create an environment named exactly `production`. Add required reviewers and prevent self-review if your GitHub plan/settings support it. The apply job is bound to this environment, so it waits for approval before running.

### 5. Migrate existing local Terraform state before the first remote plan

**Important:** the repository README and ignore rules indicate that local state has been used and is not committed. If the Azure resources already exist, do not run the first remote plan until their current Terraform state has been migrated to the dedicated backend. Otherwise Terraform may propose creating resources that already exist.

First, take a secure backup of the current local state file and verify it is the correct state for this exact configuration. Then, from the existing local Terraform working directory, sign in with Azure CLI and migrate state using the exact backend settings configured above. State migration changes where Terraform stores its state; it does not intentionally create or delete Azure resources, but it is a state-changing operation and must be done carefully.

Example (replace every placeholder; run only after backing up and verifying the current state):

```powershell
az login
terraform init -migrate-state -backend-config="resource_group_name=<STATE_RESOURCE_GROUP>" -backend-config="storage_account_name=<STATE_STORAGE_ACCOUNT>" -backend-config="container_name=<STATE_CONTAINER>" -backend-config="key=<STATE_KEY>" -backend-config="use_azuread_auth=true" -backend-config="use_oidc=false"
```

After migration, verify with `terraform state list` and confirm the expected resources are present before enabling the GitHub plan workflow. Do not run `terraform apply` as part of migration.

If there is no existing state, first confirm that the target Azure resources are not already managed by another state file and that importing/reconciliation has been planned. Do not assume an empty remote state is safe.

## Running the pipeline

1. Open **Actions → Terraform CI-CD**.
2. Select **Run workflow** on branch `main`.
3. Choose `plan` to inspect the plan without applying.
4. For a deployment, choose `apply`, enter exactly `APPLY`, and submit.
5. Review and approve the `production` environment deployment. The workflow applies the saved plan generated in the preceding job.

The saved plan artifact can contain sensitive values. It is retained for one day and must be treated as sensitive.

## Initialize locally

For a local run, set the four `TF_BACKEND_*` environment variables described above, then run:

```powershell
.\init-terraform.ps1
```

The script verifies Azure CLI authentication and supplies the complete AzureRM backend configuration. To migrate existing local state, run `.\init-terraform.ps1 -MigrateState` only after securing a backup of the state file.

## Important configuration review

The workflows do not change Azure resources by themselves. The first plan must be reviewed carefully. In particular, audit the existing hard-coded Key Vault names, tenant/object IDs, network security rules, VM zones/counts, and any duplicate Key Vault resources in the Terraform files before approving an apply.
