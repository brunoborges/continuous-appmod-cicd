#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")/.."

: "${AZURE_RESOURCE_GROUP:=rg-continuous-appmod}"
: "${AZURE_LOCATION:=eastus}"
: "${GITHUB_REPOSITORY:=$(gh repo view --json nameWithOwner --jq .nameWithOwner)}"

subscription_id=$(az account show --query id -o tsv)
tenant_id=$(az account show --query tenantId -o tsv)

az group create --name "$AZURE_RESOURCE_GROUP" --location "$AZURE_LOCATION" --output none
az deployment group create --resource-group "$AZURE_RESOURCE_GROUP" \
  --name appmod-infrastructure --template-file infra/main.bicep \
  --parameters githubRepository="$GITHUB_REPOSITORY" --output none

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
  bash scripts/deploy-azure.sh

gh variable set AZURE_CLIENT_ID --repo "$GITHUB_REPOSITORY" --body "$(output deployClientId)"
gh variable set AZURE_TENANT_ID --repo "$GITHUB_REPOSITORY" --body "$tenant_id"
gh variable set AZURE_SUBSCRIPTION_ID --repo "$GITHUB_REPOSITORY" --body "$subscription_id"
gh variable set AZURE_RESOURCE_GROUP --repo "$GITHUB_REPOSITORY" --body "$AZURE_RESOURCE_GROUP"
printf 'Azure deployment and GitHub OIDC variables configured. Merge the workflow into main to enable rollouts.\n'
