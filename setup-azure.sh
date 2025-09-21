#!/bin/bash

# Azure Infrastructure Setup Script for Fullstack K8s Application
set -e

# Colors for output
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
NC='\033[0m' # No Color

# Configuration
RESOURCE_GROUP="rg-fullstack-k8s"
CLUSTER_NAME="aks-fullstack-cluster"
LOCATION="eastus"
NODE_COUNT=3
NODE_VM_SIZE="Standard_B4ms"
ACR_NAME="acrfullstackk8s$(date +%s)"

echo -e "${BLUE}🏗️  Setting up Azure infrastructure for Fullstack K8s Application${NC}"

# Function to print colored output
print_status() {
    echo -e "${GREEN}✅ $1${NC}"
}

print_warning() {
    echo -e "${YELLOW}⚠️  $1${NC}"
}

print_error() {
    echo -e "${RED}❌ $1${NC}"
}

# Check if Azure CLI is installed
if ! command -v az &> /dev/null; then
    print_error "Azure CLI is not installed. Please install it first."
    exit 1
fi

# Check if logged in to Azure
if ! az account show &> /dev/null; then
    print_warning "Not logged in to Azure. Please log in."
    az login
fi

print_status "Azure CLI is configured"

# Create resource group
echo -e "${BLUE}📦 Creating resource group: $RESOURCE_GROUP${NC}"
az group create --name $RESOURCE_GROUP --location $LOCATION
print_status "Resource group created"

# Create Azure Container Registry
echo -e "${BLUE}🐳 Creating Azure Container Registry: $ACR_NAME${NC}"
az acr create --resource-group $RESOURCE_GROUP --name $ACR_NAME --sku Basic --admin-enabled true
print_status "Azure Container Registry created"

# Create AKS cluster
echo -e "${BLUE}☸️  Creating AKS cluster: $CLUSTER_NAME${NC}"
echo "This may take 10-15 minutes..."
az aks create \
    --resource-group $RESOURCE_GROUP \
    --name $CLUSTER_NAME \
    --node-count $NODE_COUNT \
    --node-vm-size $NODE_VM_SIZE \
    --attach-acr $ACR_NAME \
    --enable-managed-identity \
    --enable-addons monitoring \
    --generate-ssh-keys \
    --network-plugin azure \
    --network-policy azure

print_status "AKS cluster created successfully"

# Get AKS credentials
echo -e "${BLUE}🔑 Getting AKS credentials...${NC}"
az aks get-credentials --resource-group $RESOURCE_GROUP --name $CLUSTER_NAME --overwrite-existing

# Verify cluster connection
echo -e "${BLUE}✅ Verifying cluster connection...${NC}"
kubectl get nodes
print_status "Successfully connected to AKS cluster"

# Install NGINX Ingress Controller (optional)
echo -e "${BLUE}🌐 Installing NGINX Ingress Controller...${NC}"
kubectl apply -f https://raw.githubusercontent.com/kubernetes/ingress-nginx/controller-v1.8.1/deploy/static/provider/cloud/deploy.yaml

# Wait for ingress controller to be ready
echo "Waiting for NGINX Ingress Controller to be ready..."
kubectl wait --namespace ingress-nginx \
  --for=condition=ready pod \
  --selector=app.kubernetes.io/component=controller \
  --timeout=300s

print_status "NGINX Ingress Controller installed"

# Create namespace for the application (optional)
echo -e "${BLUE}📦 Creating application namespace...${NC}"
kubectl create namespace fullstack-app --dry-run=client -o yaml | kubectl apply -f -

# Display cluster information
echo -e "${BLUE}📊 Cluster Information:${NC}"
echo "Resource Group: $RESOURCE_GROUP"
echo "Cluster Name: $CLUSTER_NAME"
echo "ACR Name: $ACR_NAME"
echo "Location: $LOCATION"
echo ""

# Get ACR login server
ACR_LOGIN_SERVER=$(az acr show --name $ACR_NAME --resource-group $RESOURCE_GROUP --query "loginServer" --output tsv)
print_status "ACR Login Server: $ACR_LOGIN_SERVER"

# Create environment file for deployment
echo -e "${BLUE}📝 Creating environment configuration...${NC}"
cat > .env.deploy << EOF
# Azure Configuration
RESOURCE_GROUP=$RESOURCE_GROUP
CLUSTER_NAME=$CLUSTER_NAME
ACR_NAME=$ACR_NAME
ACR_LOGIN_SERVER=$ACR_LOGIN_SERVER
LOCATION=$LOCATION

# Kubernetes Configuration
NAMESPACE=fullstack-app
EOF

print_status "Environment configuration saved to .env.deploy"

echo -e "${GREEN}🎉 Azure infrastructure setup completed successfully!${NC}"
echo ""
echo "Next steps:"
echo "1. Update the ACR_NAME in deploy.sh: $ACR_NAME"
echo "2. Run ./deploy.sh to deploy the application"
echo "3. Monitor the deployment with: kubectl get pods -n fullstack-app"
echo ""
echo "Useful commands:"
echo "  Get cluster info: kubectl cluster-info"
echo "  Get nodes: kubectl get nodes"
echo "  Get ACR repos: az acr repository list --name $ACR_NAME"
echo "  Scale cluster: az aks scale --resource-group $RESOURCE_GROUP --name $CLUSTER_NAME --node-count 5"
echo ""
echo "To delete everything later:"
echo "  az group delete --name $RESOURCE_GROUP --yes --no-wait"