# Fullstack React + Node.js Application on Kubernetes

This project demonstrates a complete fullstack application with React frontend, Node.js backend, and MongoDB database, all running on Kubernetes (AKS).

## 🏗️ Architecture

```
┌─────────────────┐    ┌─────────────────┐    ┌─────────────────┐
│   React Frontend │────│  Node.js Backend │────│     MongoDB     │
│    (Port 3000)   │    │    (Port 5000)   │    │   (Port 27017)  │
└─────────────────┘    └─────────────────┘    └─────────────────┘
         │                        │                        │
         │                        │                        │
    LoadBalancer              ClusterIP               ClusterIP
     Service                  Service                 Service
```

## 📁 Project Structure

```
fullstack-k8s/
├── backend/                 # Node.js Express API
│   ├── server.js           # Main server file
│   ├── package.json        # Dependencies
│   ├── Dockerfile          # Backend container
│   └── .env.example        # Environment template
├── frontend/               # React application
│   ├── src/
│   │   ├── App.js         # Main React component
│   │   ├── App.css        # Styling
│   │   └── index.js       # Entry point
│   ├── public/            # Static assets
│   ├── package.json       # Dependencies
│   ├── Dockerfile         # Frontend container
│   ├── nginx.conf         # Nginx configuration
│   └── .env.example       # Environment template
├── k8s/                   # Kubernetes manifests
│   ├── mongodb-deployment.yaml     # Database deployment
│   ├── backend-deployment.yaml     # API deployment
│   ├── frontend-deployment.yaml    # Frontend deployment
│   ├── configmap.yaml             # Configuration
│   └── ingress.yaml              # Ingress rules
├── setup-azure.sh         # Azure infrastructure setup
├── deploy.sh              # Application deployment
├── local-dev.sh           # Local development setup
└── README.md              # This file
```

## 🚀 Quick Start

### Option 1: Azure Kubernetes Service (AKS)

1. **Setup Azure Infrastructure**
   ```bash
   ./setup-azure.sh
   ```
   This creates:
   - Resource group
   - AKS cluster with 3 nodes
   - Azure Container Registry
   - NGINX Ingress Controller

2. **Deploy the Application**
   ```bash
   # Update ACR name in deploy.sh with the one created above
   ./deploy.sh
   ```

3. **Access the Application**
   ```bash
   kubectl get service frontend-service
   # Visit the EXTERNAL-IP when available
   ```

### Option 2: Local Development

1. **Start Local Environment**
   ```bash
   ./local-dev.sh
   ```
   This will:
   - Start MongoDB in Docker
   - Install dependencies for both frontend and backend
   - Start both services

2. **Access the Application**
   - Frontend: http://localhost:3000
   - Backend API: http://localhost:5000
   - MongoDB: mongodb://localhost:27017

## 📱 Application Features

### Frontend (React)
- **Task Management**: Create, read, update, delete tasks
- **Real-time Updates**: Automatic refresh of task list
- **Responsive Design**: Works on desktop and mobile
- **Error Handling**: User-friendly error messages
- **Health Monitoring**: Shows backend connection status

### Backend (Node.js + Express)
- **RESTful API**: Complete CRUD operations for tasks
- **Database Integration**: MongoDB with Mongoose ODM
- **Health Checks**: `/health` endpoint for monitoring
- **Security**: Helmet for security headers, CORS enabled
- **Logging**: Morgan for request logging

### Database (MongoDB)
- **Persistent Storage**: Using Kubernetes PersistentVolumeClaim
- **Authentication**: Username/password authentication
- **Health Monitoring**: Built-in health checks

## 🔧 Development Workflow

### Local Development

1. **Make Changes**: Edit code in `frontend/` or `backend/`
2. **Test Locally**: Both services support hot reload
3. **Build Images**: Test Docker builds locally
   ```bash
   cd backend && docker build -t my-backend .
   cd frontend && docker build -t my-frontend .
   ```

### Kubernetes Deployment

1. **Build & Push**: Images are built and pushed to ACR
2. **Deploy**: Kubernetes manifests are applied
3. **Monitor**: Check deployment status
   ```bash
   kubectl get pods
   kubectl logs -l app=backend
   ```

## 🛠️ Manual Deployment Steps

If you prefer manual deployment:

### 1. Create Azure Resources

```bash
# Create resource group
az group create --name rg-fullstack-k8s --location eastus

# Create ACR
az acr create --resource-group rg-fullstack-k8s --name myacr --sku Basic

# Create AKS
az aks create \
  --resource-group rg-fullstack-k8s \
  --name aks-fullstack \
  --node-count 3 \
  --attach-acr myacr \
  --enable-managed-identity \
  --generate-ssh-keys

# Get credentials
az aks get-credentials --resource-group rg-fullstack-k8s --name aks-fullstack
```

### 2. Build and Push Images

```bash
# Backend
cd backend
az acr build --registry myacr --image fullstack-backend:latest .

# Frontend
cd ../frontend
az acr build --registry myacr --image fullstack-frontend:latest .
```

### 3. Deploy to Kubernetes

```bash
# Update image names in manifests
sed -i 's|fullstack-backend:latest|myacr.azurecr.io/fullstack-backend:latest|g' k8s/backend-deployment.yaml
sed -i 's|fullstack-frontend:latest|myacr.azurecr.io/fullstack-frontend:latest|g' k8s/frontend-deployment.yaml

# Deploy
kubectl apply -f k8s/configmap.yaml
kubectl apply -f k8s/mongodb-deployment.yaml
kubectl apply -f k8s/backend-deployment.yaml
kubectl apply -f k8s/frontend-deployment.yaml
```

## 📊 Monitoring and Management

### Check Application Status

```bash
# Get all resources
kubectl get all

# Check pod logs
kubectl logs -l app=backend
kubectl logs -l app=frontend

# Check service endpoints
kubectl get services
kubectl describe service frontend-service
```

### Scaling

```bash
# Scale backend
kubectl scale deployment backend --replicas=5

# Scale frontend
kubectl scale deployment frontend --replicas=3

# Scale AKS cluster
az aks scale --resource-group rg-fullstack-k8s --name aks-fullstack --node-count 5
```

### Database Management

```bash
# Connect to MongoDB
kubectl exec -it deployment/mongodb -- mongosh

# Backup database
kubectl exec deployment/mongodb -- mongodump --out /tmp/backup

# View database logs
kubectl logs deployment/mongodb
```

## 🔍 Troubleshooting

### Common Issues

1. **Pods not starting**
   ```bash
   kubectl describe pod <pod-name>
   kubectl logs <pod-name>
   ```

2. **Images not pulling**
   ```bash
   # Check if ACR is attached
   az aks show --resource-group rg-fullstack-k8s --name aks-fullstack --query "addonProfiles"
   ```

3. **Frontend can't reach backend**
   ```bash
   # Check service endpoints
   kubectl get endpoints
   kubectl exec -it deployment/frontend -- nslookup backend-service
   ```

4. **Database connection issues**
   ```bash
   # Check MongoDB logs
   kubectl logs deployment/mongodb
   # Test connection from backend
   kubectl exec -it deployment/backend -- curl mongodb-service:27017
   ```

### Debug Commands

```bash
# Get cluster info
kubectl cluster-info

# Check node status
kubectl get nodes -o wide

# View events
kubectl get events --sort-by=.metadata.creationTimestamp

# Port forward for local access
kubectl port-forward service/frontend-service 8080:80
kubectl port-forward service/backend-service 5000:5000

# Exec into containers
kubectl exec -it deployment/backend -- /bin/sh
kubectl exec -it deployment/frontend -- /bin/sh
```

## 🌐 Ingress Configuration

The application supports multiple ingress configurations:

### NGINX Ingress
```bash
# Install NGINX Ingress Controller
kubectl apply -f https://raw.githubusercontent.com/kubernetes/ingress-nginx/controller-v1.8.1/deploy/static/provider/cloud/deploy.yaml

# Apply ingress
kubectl apply -f k8s/ingress.yaml
```

### Azure Application Gateway
Update `k8s/ingress.yaml` to use Azure Application Gateway ingress class.

## 💰 Cost Optimization

- **Development**: Use smaller VM sizes (`Standard_B2s`)
- **Production**: Use autoscaling and appropriate VM sizes
- **Storage**: Use cheaper storage classes for non-critical data
- **Monitoring**: Use Azure Monitor for cost tracking

## 🔒 Security Best Practices

- **Container Security**: Non-root users, minimal base images
- **Network Policies**: Restrict pod-to-pod communication
- **Secrets Management**: Use Kubernetes secrets for sensitive data
- **RBAC**: Implement role-based access control
- **Image Scanning**: Scan images for vulnerabilities

## 📈 Production Considerations

- **High Availability**: Multi-region deployment
- **Monitoring**: Prometheus + Grafana setup
- **Logging**: Centralized logging with ELK stack
- **Backup**: Regular database backups
- **CI/CD**: GitHub Actions or Azure DevOps integration

## 🧹 Cleanup

To delete all resources:

```bash
# Delete Kubernetes resources
kubectl delete -f k8s/

# Delete Azure resources
az group delete --name rg-fullstack-k8s --yes --no-wait
```

## 🤝 Contributing

1. Fork the repository
2. Create a feature branch
3. Make your changes
4. Test locally and on Kubernetes
5. Submit a pull request

## 📚 Additional Resources

- [Kubernetes Documentation](https://kubernetes.io/docs/)
- [Azure Kubernetes Service](https://docs.microsoft.com/en-us/azure/aks/)
- [Docker Best Practices](https://docs.docker.com/develop/dev-best-practices/)
- [React Documentation](https://reactjs.org/docs/)
- [Node.js Best Practices](https://github.com/goldbergyoni/nodebestpractices)