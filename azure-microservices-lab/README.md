# SE4010 — Azure Microservices Deployment Lab

Complete implementation for the Azure Microservices lab (Tasks 1–6).

## Project Structure

```
azure-microservices-lab/
├── gateway/                  ← Node.js Express gateway service
│   ├── server.js
│   ├── package.json
│   ├── Dockerfile
│   └── .dockerignore
├── frontend/                 ← Static Web App frontend
│   ├── public/
│   │   ├── index.html
│   │   └── staticwebapp.config.json
│   └── .github/workflows/
│       └── azure-static-web-apps.yml
├── deploy.sh                 ← Full automated deployment script
├── cleanup.sh                ← Resource cleanup script
└── README.md
```

---

## Before You Start

1. Install [Azure CLI](https://aka.ms/installazurecli) and [Docker Desktop](https://www.docker.com/products/docker-desktop/)
2. Verify: `az --version` (need 2.50+) and `docker --version`
3. Push this repo to a **public GitHub repository**
4. Edit `deploy.sh` — set `GITHUB_REPO` to your repo URL and update `REGISTRY_NAME` if needed

---

## Task 1 — Login to Azure

```bash
# Verify CLI
az --version

# Login (opens browser)
az login

# Confirm active account
az account show

# If you have multiple subscriptions, set the right one
az account list --output table
az account set --subscription "<Subscription Name or ID>"
```

**Checklist:**
- [ ] `az --version` shows 2.50+
- [ ] `az login` completed without errors
- [ ] `az account show` shows your correct email
- [ ] `"state": "Enabled"` in the output

---

## Task 2 — Create Resource Group & Container Registry

```bash
# Create resource group
az group create --name microservices-rg --location eastus

# Create container registry (name must be globally unique)
az acr create \
  --resource-group microservices-rg \
  --name sliitmicroregistry \
  --sku Basic

# Authenticate Docker with ACR
az acr login --name sliitmicroregistry
```

> If `sliitmicroregistry` is taken, use `sliitmicroregistry<YOUR_STUDENT_ID>` and update `deploy.sh`.

**Checklist:**
- [ ] Resource group `provisioningState: Succeeded`
- [ ] ACR created successfully
- [ ] `az acr login` returns `Login Succeeded`

---

## Task 3 — Build & Push Docker Image

```bash
cd azure-microservices-lab

# Build the image
docker build -t sliitmicroregistry.azurecr.io/gateway:v1 ./gateway

# Verify the build
docker images | grep gateway

# Push to ACR
docker push sliitmicroregistry.azurecr.io/gateway:v1

# Verify in ACR
az acr repository list --name sliitmicroregistry --output table
az acr repository show-tags --name sliitmicroregistry --repository gateway --output table
```

**Checklist:**
- [ ] `docker build` completed without errors
- [ ] Image appears in `docker images`
- [ ] `docker push` succeeded
- [ ] `v1` tag visible in ACR

---

## Task 4 — Deploy Container App

```bash
# Register providers (wait ~2 min)
az provider register --namespace Microsoft.App --wait
az provider register --namespace Microsoft.OperationalInsights --wait

# Create environment
az containerapp env create \
  --name micro-env \
  --resource-group microservices-rg \
  --location eastus

# Enable ACR admin credentials
az acr update -n sliitmicroregistry --admin-enabled true
az acr credential show --name sliitmicroregistry   # note the password

# Deploy container app
az containerapp create \
  --name gateway \
  --resource-group microservices-rg \
  --environment micro-env \
  --image sliitmicroregistry.azurecr.io/gateway:v1 \
  --target-port 3000 \
  --ingress external \
  --registry-server sliitmicroregistry.azurecr.io \
  --registry-username sliitmicroregistry \
  --registry-password <YOUR_ACR_PASSWORD>

# Get the public URL
az containerapp show \
  --name gateway \
  --resource-group microservices-rg \
  --query properties.configuration.ingress.fqdn \
  --output tsv
```

**Checklist:**
- [ ] Providers registered
- [ ] Environment `micro-env` created
- [ ] Container app deployed
- [ ] Public URL returned and accessible in browser

---

## Task 5 — Deploy Static Web App

```bash
# Create static web app (authenticates with GitHub)
az staticwebapp create \
  --name sliit-frontend-app \
  --resource-group microservices-rg \
  --location eastus \
  --source https://github.com/<YOUR_USERNAME>/<YOUR_REPO> \
  --branch main \
  --app-location "/" \
  --output-location "public"

# Get the frontend URL
az staticwebapp show \
  --name sliit-frontend-app \
  --resource-group microservices-rg \
  --query defaultHostname \
  --output tsv

# Connect frontend to gateway
az staticwebapp appsettings set \
  --name sliit-frontend-app \
  --resource-group microservices-rg \
  --setting-names REACT_APP_API_URL=https://<GATEWAY_FQDN>
```

**Checklist:**
- [ ] Static Web App created
- [ ] GitHub Actions workflow ran successfully
- [ ] Frontend accessible in browser

---

## Task 6 — Verify & Cleanup

```bash
# List all resources
az resource list --resource-group microservices-rg --output table

# Test gateway health
curl https://<YOUR_GATEWAY_FQDN>/health

# View container logs
az containerapp logs show \
  --name gateway \
  --resource-group microservices-rg \
  --follow false

# !! TAKE SCREENSHOTS BEFORE CLEANUP !!

# Delete everything
az group delete --name microservices-rg --yes
```

---

## API Endpoints (via Gateway)

| Method | Path | Description |
|--------|------|-------------|
| GET | /health | Health check |
| GET | /items | List all items |
| POST | /items | Add item |
| GET | /items/:id | Get item by ID |
| GET | /orders | List all orders |
| POST | /orders | Place order |
| GET | /orders/:id | Get order by ID |
| GET | /payments | List payments |
| POST | /payments/process | Process payment |
| GET | /payments/:id | Get payment by ID |

---

## Automated Deployment (Optional)

Instead of running commands one by one, edit `deploy.sh` and run:

```bash
chmod +x deploy.sh cleanup.sh
./deploy.sh
```

This automates all 6 tasks in sequence.
