# Phase IV - Kubernetes Deployment

This directory contains Kubernetes manifests for deploying the Todo application to Minikube.

## Prerequisites

1. Minikube running
2. Docker images loaded into Minikube:
   ```bash
   minikube image load todo_backend:latest
   minikube image load todo-frontend:latest
   ```

## Configuration Files

### Backend
- `backend-deployment.yaml` - Backend Deployment and Service
- `backend-config.yaml` - Backend ConfigMap
- `backend-secrets.yaml` - Backend Secrets (DATABASE_URL, JWT_SECRET, GEMINI_API_KEY)

### Frontend
- `frontend-deployment.yaml` - Frontend Deployment and Service (NodePort)
- `frontend-config.yaml` - Frontend ConfigMap

## Deployment Steps

### 1. Update Secrets
Edit `backend-secrets.yaml` and replace placeholders with your actual values:
```yaml
database-url: "your-postgres-connection-string"
jwt-secret: "your-jwt-secret-32-chars-minimum"
gemini-api-key: "your-gemini-api-key"
```

### 2. Apply Configurations
```bash
# Apply backend configs and secrets
kubectl apply -f backend-config.yaml
kubectl apply -f backend-secrets.yaml

# Apply frontend config
kubectl apply -f frontend-config.yaml

# Deploy backend
kubectl apply -f backend-deployment.yaml

# Deploy frontend
kubectl apply -f frontend-deployment.yaml
```

### 3. Verify Deployment
```bash
# Check pods
kubectl get pods

# Check services
kubectl get services

# Check deployments
kubectl get deployments

# View backend logs
kubectl logs -l app=todo-backend --tail=50

# View frontend logs
kubectl logs -l app=todo-frontend --tail=50
```

### 4. Access the Application
```bash
# Get Minikube IP
minikube ip

# Access frontend (NodePort 30080)
minikube service todo-frontend

# Or manually:
# http://<minikube-ip>:30080
```

## Architecture

### Service Communication
- Frontend → Backend: Uses Kubernetes service DNS (`http://todo-backend:8000`)
- Backend Service: ClusterIP (internal only)
- Frontend Service: NodePort (externally accessible on port 30080)

### Resource Limits
**Backend:**
- Requests: 250m CPU, 256Mi Memory
- Limits: 500m CPU, 512Mi Memory

**Frontend:**
- Requests: 100m CPU, 128Mi Memory
- Limits: 200m CPU, 256Mi Memory

### Health Checks
Both services have:
- Liveness probes (restart if unhealthy)
- Readiness probes (remove from service if not ready)

## Scaling

### Scale Backend
```bash
kubectl scale deployment todo-backend --replicas=3
```

### Scale Frontend
```bash
kubectl scale deployment todo-frontend --replicas=3
```

## Troubleshooting

### Pods not starting
```bash
kubectl describe pod <pod-name>
kubectl logs <pod-name>
```

### Service not accessible
```bash
kubectl get svc
kubectl describe svc todo-frontend
```

### Check pod communication
```bash
# Exec into frontend pod
kubectl exec -it <frontend-pod-name> -- sh

# Try to curl backend
curl http://todo-backend:8000/health
```

## Clean Up

```bash
# Delete all resources
kubectl delete -f .

# Or delete individually
kubectl delete deployment todo-backend todo-frontend
kubectl delete service todo-backend todo-frontend
kubectl delete configmap todo-backend-config todo-frontend-config
kubectl delete secret todo-backend-secrets
```
