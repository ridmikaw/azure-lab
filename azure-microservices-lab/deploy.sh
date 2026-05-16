#!/bin/bash
# ============================================================
# SE4010 Azure Microservices Deployment Script
# Automates all 6 lab tasks in sequence
# Usage: ./deploy.sh
# ============================================================

set -e  # Exit on any error

# ---- CONFIGURATION — edit these before running ----
REGISTRY_NAME="sliitmicroregistry"        # Must be globally unique — append your student ID if needed
RESOURCE_GROUP="microservices-rg"
LOCATION="eastus"
ENV_NAME="micro-env"
APP_NAME="gateway"
STATIC_APP_NAME="sliit-frontend-app"
GITHUB_REPO="https://github.com/<YOUR_USERNAME>/<YOUR_REPO>"  # Replace before running
IMAGE_TAG="v1"
# ---------------------------------------------------

echo ""
echo "=============================================="
echo "  SE4010 Azure Microservices Deployment"
echo "=============================================="
echo ""

# ---- TASK 1: Login ----
echo "[Task 1] Checking Azure login status..."
az account show > /dev/null 2>&1 || {
  echo "Not logged in. Launching az login..."
  az login
}
echo "  Logged in as: $(az account show --query user.name -o tsv)"
echo "  Subscription: $(az account show --query name -o tsv)"
echo ""

# ---- TASK 2: Resource Group & ACR ----
echo "[Task 2] Creating Resource Group..."
az group create \
  --name "$RESOURCE_GROUP" \
  --location "$LOCATION" \
  --output none
echo "  Resource group '$RESOURCE_GROUP' ready."

echo "[Task 2] Creating Container Registry '$REGISTRY_NAME'..."
az acr create \
  --resource-group "$RESOURCE_GROUP" \
  --name "$REGISTRY_NAME" \
  --sku Basic \
  --output none 2>/dev/null || echo "  Registry already exists, continuing..."
echo "  Registry ready."

echo "[Task 2] Authenticating Docker with ACR..."
az acr login --name "$REGISTRY_NAME"
echo ""

# ---- TASK 3: Build & Push ----
FULL_IMAGE="$REGISTRY_NAME.azurecr.io/$APP_NAME:$IMAGE_TAG"

echo "[Task 3] Building Docker image: $FULL_IMAGE"
docker build -t "$FULL_IMAGE" ./gateway
echo "  Build complete."

echo "[Task 3] Pushing image to ACR..."
docker push "$FULL_IMAGE"
echo "  Push complete."

echo "[Task 3] Verifying image in ACR..."
az acr repository show-tags \
  --name "$REGISTRY_NAME" \
  --repository "$APP_NAME" \
  --output table
echo ""

# ---- TASK 4: Container App ----
echo "[Task 4] Registering Azure providers (this may take 1-2 minutes)..."
az provider register --namespace Microsoft.App --wait
az provider register --namespace Microsoft.OperationalInsights --wait
echo "  Providers registered."

echo "[Task 4] Creating Container Apps Environment '$ENV_NAME'..."
az containerapp env create \
  --name "$ENV_NAME" \
  --resource-group "$RESOURCE_GROUP" \
  --location "$LOCATION" \
  --output none 2>/dev/null || echo "  Environment already exists, continuing..."
echo "  Environment ready."

echo "[Task 4] Enabling ACR admin credentials..."
az acr update -n "$REGISTRY_NAME" --admin-enabled true --output none
ACR_PASSWORD=$(az acr credential show --name "$REGISTRY_NAME" --query passwords[0].value -o tsv)

echo "[Task 4] Deploying Container App '$APP_NAME'..."
az containerapp create \
  --name "$APP_NAME" \
  --resource-group "$RESOURCE_GROUP" \
  --environment "$ENV_NAME" \
  --image "$FULL_IMAGE" \
  --target-port 3000 \
  --ingress external \
  --registry-server "$REGISTRY_NAME.azurecr.io" \
  --registry-username "$REGISTRY_NAME" \
  --registry-password "$ACR_PASSWORD" \
  --output none

GATEWAY_FQDN=$(az containerapp show \
  --name "$APP_NAME" \
  --resource-group "$RESOURCE_GROUP" \
  --query properties.configuration.ingress.fqdn \
  --output tsv)

echo "  Gateway deployed!"
echo "  URL: https://$GATEWAY_FQDN"
echo ""

# ---- TASK 5: Static Web App ----
echo "[Task 5] Deploying Static Web App '$STATIC_APP_NAME'..."
echo "  Note: You will be prompted to authenticate with GitHub."
az staticwebapp create \
  --name "$STATIC_APP_NAME" \
  --resource-group "$RESOURCE_GROUP" \
  --location "$LOCATION" \
  --source "$GITHUB_REPO" \
  --branch main \
  --app-location "/" \
  --output-location "public" \
  --output none

FRONTEND_URL=$(az staticwebapp show \
  --name "$STATIC_APP_NAME" \
  --resource-group "$RESOURCE_GROUP" \
  --query defaultHostname \
  --output tsv)

echo "  Frontend deployed!"
echo "  URL: https://$FRONTEND_URL"

echo "[Task 5] Connecting frontend to gateway..."
az staticwebapp appsettings set \
  --name "$STATIC_APP_NAME" \
  --resource-group "$RESOURCE_GROUP" \
  --setting-names "REACT_APP_API_URL=https://$GATEWAY_FQDN" \
  --output none
echo ""

# ---- TASK 6: Verify ----
echo "[Task 6] Verifying all resources..."
az resource list --resource-group "$RESOURCE_GROUP" --output table

echo ""
echo "=============================================="
echo "  Deployment Complete!"
echo "=============================================="
echo "  Gateway:  https://$GATEWAY_FQDN"
echo "  Frontend: https://$FRONTEND_URL"
echo "  Health:   https://$GATEWAY_FQDN/health"
echo "=============================================="
echo ""
echo "  Run cleanup when done:"
echo "  az group delete --name $RESOURCE_GROUP --yes"
echo ""
