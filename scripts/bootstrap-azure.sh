#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")/.."

: "${AZURE_RESOURCE_GROUP:=rg-continuous-appmod}"
: "${AZURE_LOCATION:=eastus}"
: "${GITHUB_REPOSITORY:=$(gh repo view --json nameWithOwner --jq .nameWithOwner)}"
: "${AZURE_FEDERATED_SUBJECT:=$(gh api "repos/$GITHUB_REPOSITORY/actions/oidc/customization/sub" \
  --jq 'if .use_default and (.sub_claim_prefix | type == "string") then .sub_claim_prefix + ":ref:refs/heads/main" else error("Set AZURE_FEDERATED_SUBJECT to the exact main-branch subject for this repository OIDC configuration") end')}"

subscription_id=$(az account show --query id -o tsv)
tenant_id=$(az account show --query tenantId -o tsv)

az group create --name "$AZURE_RESOURCE_GROUP" --location "$AZURE_LOCATION" --output none
az deployment group create --resource-group "$AZURE_RESOURCE_GROUP" \
  --name appmod-infrastructure --template-file infra/main.bicep \
  --parameters githubSubject="$AZURE_FEDERATED_SUBJECT" --output none

output() {
  az deployment group show --resource-group "$AZURE_RESOURCE_GROUP" \
    --name appmod-infrastructure --query "properties.outputs.$1.value" -o tsv
}

az deployment group create --resource-group "$AZURE_RESOURCE_GROUP" \
  --name appmod-access --template-file infra/access.bicep \
  --parameters registryName="$(output registryName)" \
    pullIdentityName="$(output pullIdentityName)" \
    deployIdentityName="$(output deployIdentityName)" --output none

AZURE_RESOURCE_GROUP="$AZURE_RESOURCE_GROUP" GITHUB_REPOSITORY="$GITHUB_REPOSITORY" \
  AZURE_FEDERATED_SUBJECT="$AZURE_FEDERATED_SUBJECT" \
  bash scripts/deploy-azure.sh

gh variable set AZURE_CLIENT_ID --repo "$GITHUB_REPOSITORY" --body "$(output deployClientId)"
gh variable set AZURE_TENANT_ID --repo "$GITHUB_REPOSITORY" --body "$tenant_id"
gh variable set AZURE_SUBSCRIPTION_ID --repo "$GITHUB_REPOSITORY" --body "$subscription_id"
gh variable set AZURE_RESOURCE_GROUP --repo "$GITHUB_REPOSITORY" --body "$AZURE_RESOURCE_GROUP"
gh variable set AZURE_FEDERATED_SUBJECT --repo "$GITHUB_REPOSITORY" --body "$AZURE_FEDERATED_SUBJECT"
printf 'Azure deployment and GitHub OIDC variables configured. Merge the workflow into main to enable rollouts.\n'
