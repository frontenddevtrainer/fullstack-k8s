#!/bin/bash

# Fullstack K8s Deployment Script
set -e

# Colors for output
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
NC='\033[0m' # No Color

# Configuration
ACR_NAME="eduaz400batchdemo"
RESOURCE_GROUP="edu-az400-batch"
CLUSTER_NAME="aks-hello-world"
NAMESPACE="${NAMESPACE:-default}"

echo -e "${BLUE}🚀 Starting Fullstack K8s Deployment${NC}"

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

# Check if kubectl is configured
if ! kubectl cluster-info &> /dev/null; then
    print_error "kubectl is not configured or cluster is not reachable"
    exit 1
fi

print_status "Connected to Kubernetes cluster"

# Build and push Docker images
echo -e "${BLUE}📦 Building and pushing Docker images...${NC}"

# Backend
echo "Building backend image..."
cd backend
docker build -t fullstack-backend:latest .
docker tag fullstack-backend:latest $ACR_NAME.azurecr.io/fullstack-backend:latest

echo "Pushing backend image..."
docker push $ACR_NAME.azurecr.io/fullstack-backend:latest

print_status "Backend image pushed successfully"

# Frontend
cd ../frontend
echo "Building frontend image..."
docker build -t fullstack-frontend:latest .
docker tag fullstack-frontend:latest $ACR_NAME.azurecr.io/fullstack-frontend:latest

echo "Pushing frontend image..."
docker push $ACR_NAME.azurecr.io/fullstack-frontend:latest

print_status "Frontend image pushed successfully"

cd ..

# Update deployment manifests with ACR images
echo -e "${BLUE}📝 Updating deployment manifests...${NC}"

sed -i.bak "s|image: fullstack-backend:latest|image: $ACR_NAME.azurecr.io/fullstack-backend:latest|g" k8s/backend-deployment.yaml
sed -i.bak "s|image: fullstack-frontend:latest|image: $ACR_NAME.azurecr.io/fullstack-frontend:latest|g" k8s/frontend-deployment.yaml

print_status "Deployment manifests updated"

# Deploy to Kubernetes
echo -e "${BLUE}☸️  Deploying to Kubernetes...${NC}"

# Apply configuration first
echo "Applying ConfigMaps and Secrets..."
kubectl apply -f k8s/configmap.yaml -n $NAMESPACE

# Deploy MongoDB
echo "Deploying MongoDB..."
kubectl apply -f k8s/mongodb-deployment.yaml -n $NAMESPACE

# Wait for MongoDB to be ready
echo "Waiting for MongoDB to be ready..."
kubectl wait --for=condition=available --timeout=300s deployment/mongodb -n $NAMESPACE

# Deploy Backend
echo "Deploying Backend..."
kubectl apply -f k8s/backend-deployment.yaml -n $NAMESPACE

# Wait for Backend to be ready
echo "Waiting for Backend to be ready..."
kubectl wait --for=condition=available --timeout=300s deployment/backend -n $NAMESPACE

# Deploy Frontend
echo "Deploying Frontend..."
kubectl apply -f k8s/frontend-deployment.yaml -n $NAMESPACE

# Wait for Frontend to be ready
echo "Waiting for Frontend to be ready..."
kubectl wait --for=condition=available --timeout=300s deployment/frontend -n $NAMESPACE

# Optionally deploy ingress
if [ "$DEPLOY_INGRESS" = "true" ]; then
    echo "Deploying Ingress..."
    kubectl apply -f k8s/ingress.yaml -n $NAMESPACE
fi

print_status "All deployments completed successfully!"

# Display deployment status
echo -e "${BLUE}📊 Deployment Status:${NC}"
kubectl get deployments -n $NAMESPACE
echo ""
kubectl get services -n $NAMESPACE
echo ""
kubectl get pods -n $NAMESPACE

# Get external IP
echo -e "${BLUE}🌐 Getting external access information...${NC}"
EXTERNAL_IP=$(kubectl get service frontend-service -n $NAMESPACE -o jsonpath='{.status.loadBalancer.ingress[0].ip}')

if [ -z "$EXTERNAL_IP" ] || [ "$EXTERNAL_IP" = "null" ]; then
    print_warning "External IP not yet assigned. Run 'kubectl get service frontend-service' to check status."
    echo "You can also use port-forward for local access:"
    echo "kubectl port-forward service/frontend-service 8080:80"
else
    print_status "Application is accessible at: http://$EXTERNAL_IP"
fi

echo -e "${GREEN}🎉 Deployment completed successfully!${NC}"
echo ""
echo "Useful commands:"
echo "  View pods: kubectl get pods"
echo "  View services: kubectl get services"
echo "  View logs: kubectl logs -l app=backend"
echo "  Scale backend: kubectl scale deployment backend --replicas=5"