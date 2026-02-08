# Phase IV - Helm Charts

Production-ready Helm charts for deploying the Todo application to Kubernetes.

## 📁 Folder Structure

```
helm/
└── todo-app/                    # Parent Helm chart
    ├── Chart.yaml              # Chart metadata
    ├── values.yaml             # Default values
    ├── values-production.yaml  # Production values (with secrets)
    └── charts/                 # Subcharts
        ├── backend/            # Backend subchart
        │   ├── Chart.yaml
        │   ├── values.yaml
        │   └── templates/
        │       ├── _helpers.tpl      # Template helpers
        │       ├── deployment.yaml   # Backend Deployment
        │       ├── service.yaml      # Backend Service (ClusterIP)
        │       ├── configmap.yaml    # Backend ConfigMap
        │       └── secret.yaml       # Backend Secrets
        └── frontend/           # Frontend subchart
            ├── Chart.yaml
            ├── values.yaml
            └── templates/
                ├── _helpers.tpl      # Template helpers
                ├── deployment.yaml   # Frontend Deployment
                ├── service.yaml      # Frontend Service (NodePort)
                └── configmap.yaml    # Frontend ConfigMap
```

## 🚀 Quick Start

### Prerequisites

1. **Minikube running**
   ```bash
   minikube start
   ```

2. **Helm installed**
   ```bash
   # Check Helm version (v3.x required)
   helm version
   ```

3. **Docker images loaded into Minikube**
   ```bash
   minikube image load todo_backend:latest
   minikube image load todo-frontend:latest
   ```

### Installation

#### Option 1: Deploy with Default Values (Development)

```bash
# Navigate to helm directory
cd helm

# Install the chart
helm install todo-app ./todo-app

# Check deployment status
helm status todo-app
kubectl get pods
kubectl get services
```

#### Option 2: Deploy with Production Values

```bash
# Deploy with production secrets
helm install todo-app ./todo-app -f ./todo-app/values-production.yaml

# Or override specific values
helm install todo-app ./todo-app \
  --set backend.secrets.databaseUrl="your-db-url" \
  --set backend.secrets.jwtSecret="your-jwt-secret" \
  --set backend.secrets.geminiApiKey="your-gemini-key"
```

### Accessing the Application

```bash
# Get frontend URL
minikube service todo-app-frontend --url

# Or get Minikube IP and access via NodePort
minikube ip
# Then open: http://<minikube-ip>:30080
```

## 📋 Configuration

### Global Values

```yaml
global:
  environment: production          # Environment name
  imagePullPolicy: Never          # Use local images
```

### Backend Configuration

```yaml
backend:
  enabled: true
  replicaCount: 2                 # Number of replicas

  image:
    repository: todo_backend
    tag: latest
    pullPolicy: Never

  service:
    type: ClusterIP
    port: 8000

  resources:
    requests:
      memory: "256Mi"
      cpu: "250m"
    limits:
      memory: "512Mi"
      cpu: "500m"

  config:
    jwtAlgorithm: "HS256"
    jwtAudience: "todo-api"
    jwtIssuer: "better-auth"
    corsOrigins: "http://localhost:3000,http://todo-frontend:3000"
    environment: "production"
    geminiModel: "gemini-2.5-flash"

  secrets:
    databaseUrl: "postgresql://..."
    jwtSecret: "your-secret"
    geminiApiKey: "your-key"
```

### Frontend Configuration

```yaml
frontend:
  enabled: true
  replicaCount: 2

  image:
    repository: todo-frontend
    tag: latest
    pullPolicy: Never

  service:
    type: NodePort
    port: 3000
    nodePort: 30080              # Fixed NodePort

  resources:
    requests:
      memory: "128Mi"
      cpu: "100m"
    limits:
      memory: "256Mi"
      cpu: "200m"

  config:
    apiUrl: "http://todo-app-backend:8000"  # Kubernetes service DNS
```

## 🛠️ Helm Commands

### Installation

```bash
# Install
helm install todo-app ./todo-app

# Install with custom release name
helm install my-todo-app ./todo-app

# Install in specific namespace
helm install todo-app ./todo-app -n todo-namespace --create-namespace

# Dry run to see what will be deployed
helm install todo-app ./todo-app --dry-run --debug
```

### Upgrades

```bash
# Upgrade existing release
helm upgrade todo-app ./todo-app

# Upgrade with new values
helm upgrade todo-app ./todo-app -f values-production.yaml

# Rollback to previous version
helm rollback todo-app

# Rollback to specific revision
helm rollback todo-app 2
```

### Management

```bash
# List releases
helm list

# Get release status
helm status todo-app

# Get release values
helm get values todo-app

# Get release manifest
helm get manifest todo-app

# Release history
helm history todo-app
```

### Uninstallation

```bash
# Uninstall release
helm uninstall todo-app

# Uninstall and keep history
helm uninstall todo-app --keep-history
```

## 🔍 Verification

### Check Deployment Status

```bash
# View all resources
kubectl get all

# View pods with details
kubectl get pods -o wide

# View services
kubectl get services

# View deployments
kubectl get deployments

# View configmaps
kubectl get configmaps

# View secrets
kubectl get secrets
```

### Check Logs

```bash
# Backend logs
kubectl logs -l app=todo-backend --tail=50

# Frontend logs
kubectl logs -l app=todo-frontend --tail=50

# Specific pod logs
kubectl logs <pod-name> -f
```

### Test Connectivity

```bash
# Test backend health (from within cluster)
kubectl run test --image=curlimages/curl --rm -it --restart=Never -- \
  curl http://todo-app-backend:8000/health

# Test frontend (external access)
curl http://$(minikube ip):30080
```

## 🎯 Advanced Usage

### Scaling

```bash
# Scale backend
helm upgrade todo-app ./todo-app --set backend.replicaCount=3

# Scale frontend
helm upgrade todo-app ./todo-app --set frontend.replicaCount=4

# Or using kubectl
kubectl scale deployment todo-app-backend --replicas=3
kubectl scale deployment todo-app-frontend --replicas=4
```

### Resource Updates

```bash
# Update backend resources
helm upgrade todo-app ./todo-app \
  --set backend.resources.limits.memory=1Gi \
  --set backend.resources.limits.cpu=1000m
```

### Selective Deployment

```bash
# Deploy only backend
helm install backend-only ./todo-app --set frontend.enabled=false

# Deploy only frontend
helm install frontend-only ./todo-app --set backend.enabled=false
```

## 🔐 Security Best Practices

### Managing Secrets

1. **Never commit secrets to version control**
   - Add `values-production.yaml` to `.gitignore`
   - Use separate values files for each environment

2. **Use external secret management**
   ```bash
   # Example with Sealed Secrets
   kubectl create secret generic backend-secrets \
     --from-literal=database-url="..." \
     --from-literal=jwt-secret="..." \
     --from-literal=gemini-api-key="..." \
     --dry-run=client -o yaml | \
     kubeseal -o yaml > sealed-backend-secrets.yaml
   ```

3. **Use Kubernetes secrets from command line**
   ```bash
   helm install todo-app ./todo-app \
     --set backend.secrets.databaseUrl="$(cat db-url.txt)" \
     --set backend.secrets.jwtSecret="$(cat jwt-secret.txt)" \
     --set backend.secrets.geminiApiKey="$(cat gemini-key.txt)"
   ```

## 📊 Monitoring

### Resource Usage

```bash
# CPU and Memory usage
kubectl top pods

# Detailed pod metrics
kubectl describe pod <pod-name>
```

### Events

```bash
# View cluster events
kubectl get events --sort-by='.lastTimestamp'

# View events for specific pod
kubectl describe pod <pod-name>
```

## 🐛 Troubleshooting

### Pods Not Starting

```bash
# Check pod status
kubectl get pods

# Describe pod
kubectl describe pod <pod-name>

# Check logs
kubectl logs <pod-name>

# Check previous logs (if crashed)
kubectl logs <pod-name> --previous
```

### Service Not Accessible

```bash
# Check service endpoints
kubectl get endpoints

# Test service from within cluster
kubectl run test --image=curlimages/curl --rm -it --restart=Never -- \
  curl http://todo-app-backend:8000/health
```

### Image Pull Errors

```bash
# Verify images are loaded
minikube image ls | grep todo

# Load images if missing
minikube image load todo_backend:latest
minikube image load todo-frontend:latest
```

## 🔄 CI/CD Integration

### Example GitHub Actions

```yaml
name: Deploy to Minikube

on:
  push:
    branches: [ main ]

jobs:
  deploy:
    runs-on: ubuntu-latest
    steps:
      - uses: actions/checkout@v3

      - name: Start Minikube
        run: minikube start

      - name: Build Docker images
        run: |
          docker build -t todo_backend:latest ./backend
          docker build -t todo-frontend:latest ./frontend

      - name: Load images to Minikube
        run: |
          minikube image load todo_backend:latest
          minikube image load todo-frontend:latest

      - name: Deploy with Helm
        run: |
          helm upgrade --install todo-app ./helm/todo-app \
            --set backend.secrets.databaseUrl="${{ secrets.DB_URL }}" \
            --set backend.secrets.jwtSecret="${{ secrets.JWT_SECRET }}" \
            --set backend.secrets.geminiApiKey="${{ secrets.GEMINI_KEY }}"
```

## 📚 Additional Resources

- [Helm Documentation](https://helm.sh/docs/)
- [Kubernetes Documentation](https://kubernetes.io/docs/)
- [Minikube Documentation](https://minikube.sigs.k8s.io/docs/)
- [Best Practices Guide](https://helm.sh/docs/chart_best_practices/)

## 🤝 Support

For issues or questions:
1. Check pod logs: `kubectl logs <pod-name>`
2. Check events: `kubectl describe pod <pod-name>`
3. Review Helm status: `helm status todo-app`
