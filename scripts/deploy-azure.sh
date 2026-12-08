#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")/.."

: "${AZURE_RESOURCE_GROUP:?Set AZURE_RESOURCE_GROUP to the bootstrapped resource group}"
: "${GITHUB_REPOSITORY:=$(gh repo view --json nameWithOwner --jq .nameWithOwner)}"
: "${AZURE_FEDERATED_SUBJECT:=$(gh variable get AZURE_FEDERATED_SUBJECT --repo "$GITHUB_REPOSITORY")}"
: "${IMAGE_TAG:=$(git rev-parse HEAD)}"

az deployment group create --resource-group "$AZURE_RESOURCE_GROUP" \
  --name appmod-infrastructure --template-file infra/main.bicep \
  --parameters githubSubject="$AZURE_FEDERATED_SUBJECT" --output none

output() {
  az deployment group show --resource-group "$AZURE_RESOURCE_GROUP" \
    --name appmod-infrastructure --query "properties.outputs.$1.value" -o tsv
}

registry=$(output registryName)
app=$(output appName)
az acr build --resource-group "$AZURE_RESOURCE_GROUP" \
  --registry "$registry" --image "todo-webapp:$IMAGE_TAG" \
  --platform linux/amd64 --file Dockerfile .

digest=$(az acr repository show --resource-group "$AZURE_RESOURCE_GROUP" --name "$registry" \
  --image "todo-webapp:$IMAGE_TAG" --query digest -o tsv)
server=$(az acr show --resource-group "$AZURE_RESOURCE_GROUP" \
  --name "$registry" --query loginServer -o tsv)
image="$server/todo-webapp@$digest"
revision_suffix="r${IMAGE_TAG:0:7}-$(date -u +%Y%m%d%H%M%S)"

az deployment group create --resource-group "$AZURE_RESOURCE_GROUP" \
  --name appmod-application --template-file infra/app.bicep \
  --parameters appName="$app" environmentName="$(output environmentName)" \
    registryName="$registry" pullIdentityName="$(output pullIdentityName)" \
    image="$image" revisionSuffix="$revision_suffix" --output none

resource_id="/subscriptions/$(az account show --query id -o tsv)/resourceGroups/$AZURE_RESOURCE_GROUP/providers/Microsoft.App/containerApps/$app"
ready=false
for ((attempt=1; attempt<=60; attempt++)); do
  latest=$(az resource show --ids "$resource_id" --api-version 2025-01-01 \
    --query properties.latestRevisionName -o tsv)
  healthy=$(az resource show --ids "$resource_id" --api-version 2025-01-01 \
    --query properties.latestReadyRevisionName -o tsv)
  if [[ "$latest" == "$app--$revision_suffix" && "$latest" == "$healthy" ]]; then
    ready=true
    break
  fi
  sleep 10
done
if [[ "$ready" != true ]]; then
  printf 'Deployment failed: latest revision did not become ready within 10 minutes.\n' >&2
  exit 1
fi

deployed_image=$(az resource show --ids "$resource_id" --api-version 2025-01-01 \
  --query 'properties.template.containers[0].image' -o tsv)
if [[ "$deployed_image" != "$image" ]]; then
  printf 'Deployment failed: running configuration does not match the requested image digest.\n' >&2
  exit 1
fi

url=$(az deployment group show --resource-group "$AZURE_RESOURCE_GROUP" \
  --name appmod-application --query properties.outputs.url.value -o tsv)
curl --fail --silent --show-error --retry 12 --retry-delay 10 --retry-all-errors \
  --output /dev/null "$url"
printf 'Deployed %s\nRevision: %s\nImage: %s\n' "$url" "$latest" "$image"
if [[ -n "${GITHUB_STEP_SUMMARY:-}" ]]; then
  printf '### Azure Container Apps\n\nApp: %s\n\nRevision: %s\n\nImage: %s\n' \
    "$url" "$latest" "$image" >> "$GITHUB_STEP_SUMMARY"
fi
