# Connecting the pipeline to Azure (optional)

Without this, the `terraform` workflow is skipped and the repo still runs all of its security checks. Follow these steps to let GitHub plan and apply to a **dedicated dev subscription**. Azure Firewall is the main cost; set `deploy_firewall = false` while experimenting.

## 1. Remote state (Entra ID auth only)

```bash
SUB=<subscription-guid>
LOC=brazilsouth
RG=rg-tfstate
SA=sttfstate$RANDOM          # must be globally unique

az account set --subscription "$SUB"
az group create -n "$RG" -l "$LOC" --tags owner=platform-team
az storage account create -n "$SA" -g "$RG" -l "$LOC" \
  --sku Standard_ZRS --kind StorageV2 --min-tls-version TLS1_2 \
  --allow-blob-public-access false --allow-shared-key-access false
az storage account blob-service-properties update --account-name "$SA" -g "$RG" \
  --enable-versioning true --enable-delete-retention true --delete-retention-days 30
az storage container create --name tfstate --account-name "$SA" --auth-mode login
```

## 2. Two identities, federated to two GitHub environments

```bash
REPO=<github-user>/azure-secure-landing-zone
SCOPE_STATE="/subscriptions/$SUB/resourceGroups/$RG/providers/Microsoft.Storage/storageAccounts/$SA/blobServices/default/containers/tfstate"

for role in plan apply; do
  az identity create -n "id-gh-lz-$role" -g "$RG"
  az identity federated-credential create --name "gh-dev-$role" \
    --identity-name "id-gh-lz-$role" --resource-group "$RG" \
    --issuer https://token.actions.githubusercontent.com \
    --subject "repo:$REPO:environment:dev-$role" \
    --audiences api://AzureADTokenExchange
done

PLAN_ID=$(az identity show -n id-gh-lz-plan -g "$RG" --query principalId -o tsv)
APPLY_ID=$(az identity show -n id-gh-lz-apply -g "$RG" --query principalId -o tsv)

# plan: read-only
az role assignment create --assignee-object-id "$PLAN_ID" --assignee-principal-type ServicePrincipal \
  --role Reader --scope "/subscriptions/$SUB"
az role assignment create --assignee-object-id "$PLAN_ID" --assignee-principal-type ServicePrincipal \
  --role "Storage Blob Data Reader" --scope "$SCOPE_STATE"

# apply: creates role assignments, policy assignments and PIM eligibility
az role assignment create --assignee-object-id "$APPLY_ID" --assignee-principal-type ServicePrincipal \
  --role Owner --scope "/subscriptions/$SUB"
az role assignment create --assignee-object-id "$APPLY_ID" --assignee-principal-type ServicePrincipal \
  --role "Storage Blob Data Contributor" --scope "$SCOPE_STATE"
```

Owner on a dedicated dev subscription is the simple option. To tighten it, replace Owner with Contributor + Resource Policy Contributor + User Access Administrator, the last one with a role-assignment condition that limits which roles it can grant.

The plan job runs with `-lock=false` because its identity cannot take a write lease on the state blob. Only the apply job locks state.

## 3. GitHub environments and variables

In **Settings → Environments**:

- `dev-plan`: no protection rules.
- `dev-apply`: add yourself under **Required reviewers**, and limit deployment branches to `main`.

Then set variables (identifiers, not secrets):

```bash
TENANT=$(az account show --query tenantId -o tsv)

gh variable set AZURE_TENANT_ID        --repo "$REPO" --body "$TENANT"
gh variable set AZURE_SUBSCRIPTION_ID  --repo "$REPO" --body "$SUB"
gh variable set TFSTATE_RESOURCE_GROUP --repo "$REPO" --body "$RG"
gh variable set TFSTATE_STORAGE_ACCOUNT --repo "$REPO" --body "$SA"
gh variable set TFSTATE_CONTAINER      --repo "$REPO" --body tfstate
gh variable set TF_OWNER               --repo "$REPO" --body platform-team
gh variable set SECURITY_CONTACT_EMAIL --repo "$REPO" --body security@example.com

gh variable set AZURE_CLIENT_ID --repo "$REPO" --env dev-plan \
  --body "$(az identity show -n id-gh-lz-plan -g "$RG" --query clientId -o tsv)"
gh variable set AZURE_CLIENT_ID --repo "$REPO" --env dev-apply \
  --body "$(az identity show -n id-gh-lz-apply -g "$RG" --query clientId -o tsv)"

# Optional: Entra ID groups for PIM eligibility and Key Vault administration
# gh variable set PLATFORM_ADMINS_GROUP_ID  --repo "$REPO" --body <group-object-id>
# gh variable set KEY_VAULT_ADMINS_GROUP_ID --repo "$REPO" --body <group-object-id>
```

## 4. Run it

Open a pull request: `ci` runs the security gates and `terraform / plan (dev)` posts the plan to the job summary. Merge to `main`, read the plan, and approve the `dev-apply` deployment.

## 5. Clean up

```bash
cd environments/dev && terraform destroy
```

The Key Vault has purge protection, so its name stays reserved for 90 days after deletion.
