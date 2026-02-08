# Helm Chart Deployment Guide for Todo Application

## Overview

This guide covers deploying the Todo application (FastAPI backend + Next.js frontend) to Kubernetes using Helm charts.

## Prerequisites

1. **Kubernetes Cluster**: Minikube, Kind, or production cluster
2. **Helm 3.x** installed
3. **kubectl** configured
4. **Docker images** built and available (for Minikube: use `eval $(minikube docker-env)`)

## Project Structure

```
charts/
├── todo-backend/          # FastAPI backend Helm chart
│   ├── Chart.yaml
│   ├── values.yaml
│   └── templates/
│       ├── _helpers.tpl
│       ├── configmap.yaml
│       ├── deployment.yaml
│       └── service.yaml
│
├── todo-frontend/         # Next.js frontend Helm chart
│   ├── Chart.yaml
│   ├── values.yaml
│   └── templates/
│       ├── _helpers.tpl
│       ├── configmap.yaml
│       ├── deployment.yaml
│       ├── ingress.yaml
│       └── service.yaml
│
├── todo-secrets-template.yaml  # Secret template (DO NOT commit actual secrets!)
└── DEPLOYMENT_GUIDE.md         # This file
```

## Changes Made to Align with Your Project

### Backend ConfigMap Updates

**Added environment variables** to match your `backend/src/core/config.py`:

```yaml
# Non-sensitive configuration
APP_NAME: "todo-api"
ENVIRONMENT: "production"
LOG_LEVEL: "INFO"
CORS_ORIGINS: "http://todo.local,http://localhost:3000"

# JWT configuration (non-sensitive)
JWT_ALGORITHM: "HS256"
JWT_AUDIENCE: "todo-api"
JWT_ISSUER: "better-auth"

# Gemini model configuration
GEMINI_MODEL: "gemini-2.0-flash"
```

### Database Configuration

**Changed from SQLite to PostgreSQL**:
```yaml
databaseUrl: "postgresql://postgres:postgres@postgres-service.todo-app.svc.cluster.local:5432/todo_db"
```

**Note**: You'll need to deploy PostgreSQL separately or use an external database.

### Required Secrets

Your application requires these secrets (defined in `backend/.env.example`):
- `JWT_SECRET` (minimum 32 characters)
- `GEMINI_API_KEY` (from Google Gemini)

## Deployment Steps

### Step 1: Create Namespace

```bash
kubectl create namespace todo-app
```

### Step 2: Create Secrets

**Option A: Using kubectl (Quick for development)**

```bash
# Generate a secure JWT secret
JWT_SECRET=$(openssl rand -base64 32)

# Create secret with your actual values
kubectl create secret generic todo-secrets \
  --from-literal=JWT_SECRET="$JWT_SECRET" \
  --from-literal=GEMINI_API_KEY='your-actual-gemini-api-key-here' \
  --namespace=todo-app
```

**Option B: Using the template file (Recommended for production)**

```bash
# 1. Copy the template
cp todo-secrets-template.yaml todo-secrets.yaml

# 2. Edit todo-secrets.yaml and replace base64-encoded values
# To encode: echo -n "your-secret-value" | base64

# 3. Apply the secret
kubectl apply -f todo-secrets.yaml -n todo-app

# 4. DELETE the file (never commit secrets!)
rm todo-secrets.yaml
```

**Verify secret creation:**
```bash
kubectl get secret todo-secrets -n todo-app
kubectl describe secret todo-secrets -n todo-app
```

### Step 3: Deploy PostgreSQL (Optional - if not using external DB)

If you need a PostgreSQL database in your cluster:

```bash
# Using Helm Bitnami chart
helm repo add bitnami https://charts.bitnami.com/bitnami
helm repo update

helm install postgres bitnami/postgresql \
  --namespace todo-app \
  --set auth.username=postgres \
  --set auth.password=postgres \
  --set auth.database=todo_db \
  --set primary.service.name=postgres-service
```

**Or** update the `DATABASE_URL` in `values.yaml` to point to your external database.

### Step 4: Build Docker Images (Minikube)

If using Minikube, build images in Minikube's Docker daemon:

```bash
# Point Docker CLI to Minikube's Docker daemon
eval $(minikube docker-env)

# Build backend image
cd backend
docker build -t todo-backend:latest .

# Build frontend image
cd ../frontend
docker build -t todo-frontend:latest .

# Verify images are available
docker images | grep todo
```

### Step 5: Deploy Backend

```bash
helm install todo-backend ./charts/todo-backend \
  --namespace todo-app \
  --values ./charts/todo-backend/values.yaml
```

**Verify backend deployment:**
```bash
kubectl get pods -n todo-app -l app.kubernetes.io/name=todo-backend
kubectl logs -n todo-app -l app.kubernetes.io/name=todo-backend
```

### Step 6: Deploy Frontend

```bash
helm install todo-frontend ./charts/todo-frontend \
  --namespace todo-app \
  --values ./charts/todo-frontend/values.yaml
```

**Verify frontend deployment:**
```bash
kubectl get pods -n todo-app -l app.kubernetes.io/name=todo-frontend
kubectl logs -n todo-app -l app.kubernetes.io/name=todo-frontend
```

### Step 7: Enable Ingress (Minikube)

```bash
# Enable ingress addon
minikube addons enable ingress

# Verify ingress controller is running
kubectl get pods -n ingress-nginx
```

### Step 8: Configure Local DNS

Add to your `/etc/hosts` (Linux/Mac) or `C:\Windows\System32\drivers\etc\hosts` (Windows):

```
<MINIKUBE_IP> todo.local
```

Get Minikube IP:
```bash
minikube ip
```

### Step 9: Access the Application

```bash
# Frontend
http://todo.local

# Backend API (via Ingress)
http://todo.local/api

# Backend health check
http://todo.local/api/health
```

## Verification Commands

### Check All Resources

```bash
kubectl get all -n todo-app
```

### Check ConfigMaps

```bash
kubectl get configmap -n todo-app
kubectl describe configmap todo-backend-config -n todo-app
kubectl describe configmap todo-frontend-config -n todo-app
```

### Check Secrets

```bash
kubectl get secret -n todo-app
kubectl describe secret todo-secrets -n todo-app
```

### Check Ingress

```bash
kubectl get ingress -n todo-app
kubectl describe ingress todo-frontend -n todo-app
```

### View Logs

```bash
# Backend logs
kubectl logs -n todo-app -l app.kubernetes.io/name=todo-backend --tail=100 -f

# Frontend logs
kubectl logs -n todo-app -l app.kubernetes.io/name=todo-frontend --tail=100 -f
```

### Execute Commands in Pods

```bash
# Backend shell
kubectl exec -it -n todo-app deployment/todo-backend -- /bin/bash

# Frontend shell
kubectl exec -it -n todo-app deployment/todo-frontend -- /bin/sh
```

## Updating Deployments

### Update Configuration

```bash
# Edit values.yaml, then upgrade
helm upgrade todo-backend ./charts/todo-backend \
  --namespace todo-app \
  --values ./charts/todo-backend/values.yaml

helm upgrade todo-frontend ./charts/todo-frontend \
  --namespace todo-app \
  --values ./charts/todo-frontend/values.yaml
```

### Update Secrets

```bash
# Delete existing secret
kubectl delete secret todo-secrets -n todo-app

# Recreate with new values
kubectl create secret generic todo-secrets \
  --from-literal=JWT_SECRET='new-secret-value' \
  --from-literal=GEMINI_API_KEY='new-api-key' \
  --namespace=todo-app

# Restart deployments to pick up new secrets
kubectl rollout restart deployment/todo-backend -n todo-app
```

### Update Docker Images

```bash
# Rebuild images (in Minikube Docker env)
eval $(minikube docker-env)
docker build -t todo-backend:latest ./backend
docker build -t todo-frontend:latest ./frontend

# Restart deployments to use new images
kubectl rollout restart deployment/todo-backend -n todo-app
kubectl rollout restart deployment/todo-frontend -n todo-app

# Monitor rollout
kubectl rollout status deployment/todo-backend -n todo-app
kubectl rollout status deployment/todo-frontend -n todo-app
```

## Uninstalling

```bash
# Uninstall Helm releases
helm uninstall todo-frontend -n todo-app
helm uninstall todo-backend -n todo-app
helm uninstall postgres -n todo-app  # if you installed it

# Delete secrets
kubectl delete secret todo-secrets -n todo-app

# Delete namespace (removes everything)
kubectl delete namespace todo-app
```

## Troubleshooting

### Pods Not Starting

```bash
# Check pod status
kubectl get pods -n todo-app

# Describe pod for events
kubectl describe pod <pod-name> -n todo-app

# Check logs
kubectl logs <pod-name> -n todo-app
```

### Image Pull Errors

If you see `ImagePullBackOff`:
- Verify `imagePullPolicy: Never` is set in values.yaml
- Ensure you built images in Minikube's Docker daemon: `eval $(minikube docker-env)`
- Check images are available: `docker images | grep todo`

### ConfigMap/Secret Not Loading

```bash
# Verify ConfigMap exists and has correct data
kubectl get configmap todo-backend-config -n todo-app -o yaml

# Verify Secret exists
kubectl get secret todo-secrets -n todo-app -o yaml

# Check pod environment variables
kubectl exec -n todo-app deployment/todo-backend -- env | grep -E "(DATABASE|JWT|GEMINI)"
```

### Database Connection Issues

```bash
# Test backend can reach database
kubectl exec -n todo-app deployment/todo-backend -- \
  python -c "import psycopg2; print('DB connection OK')"

# Check PostgreSQL is running (if using in-cluster)
kubectl get pods -n todo-app -l app.kubernetes.io/name=postgresql
```

### Ingress Not Working

```bash
# Verify Ingress controller is running
kubectl get pods -n ingress-nginx

# Check Ingress resource
kubectl describe ingress todo-frontend -n todo-app

# Check Ingress logs
kubectl logs -n ingress-nginx -l app.kubernetes.io/name=ingress-nginx
```

## Production Considerations

### 1. Use External Database
Replace in-cluster PostgreSQL with managed database (AWS RDS, Google Cloud SQL, etc.):
```yaml
config:
  databaseUrl: "postgresql://user:pass@prod-db-hostname:5432/todo_db?sslmode=require"
```

### 2. Secure Secrets Management
- Use **Sealed Secrets**, **External Secrets Operator**, or cloud-provider secret managers
- Never commit actual secrets to Git

### 3. Resource Limits
Adjust based on load testing:
```yaml
resources:
  limits:
    cpu: 1000m
    memory: 1Gi
  requests:
    cpu: 250m
    memory: 256Mi
```

### 4. Horizontal Pod Autoscaling (HPA)

```bash
kubectl autoscale deployment todo-backend \
  --cpu-percent=70 \
  --min=2 \
  --max=10 \
  -n todo-app
```

### 5. Enable TLS
Configure cert-manager and Let's Encrypt for HTTPS:
```yaml
ingress:
  annotations:
    cert-manager.io/cluster-issuer: "letsencrypt-prod"
  tls:
    - secretName: todo-tls
      hosts:
        - todo.yourdomain.com
```

### 6. Monitoring and Logging
- Deploy Prometheus and Grafana for metrics
- Use ELK/EFK stack for centralized logging
- Add liveness/readiness probes tuning

### 7. Backup Strategy
- Regular database backups
- Persistent volume snapshots
- Configuration backups (Git)

## Environment-Specific Values

Create separate values files for different environments:

```bash
# Development
helm install todo-backend ./charts/todo-backend -f values-dev.yaml -n todo-app-dev

# Staging
helm install todo-backend ./charts/todo-backend -f values-staging.yaml -n todo-app-staging

# Production
helm install todo-backend ./charts/todo-backend -f values-prod.yaml -n todo-app-prod
```

## Summary of Key Changes

✅ **Backend ConfigMap**: Added all required environment variables from config.py
✅ **Database**: Changed from SQLite to PostgreSQL
✅ **Secrets**: Created template for JWT_SECRET and GEMINI_API_KEY
✅ **Service Communication**: Using Kubernetes DNS for backend-to-frontend communication
✅ **Health Probes**: Configured for both services
✅ **Resource Limits**: Set reasonable defaults
✅ **Ingress**: Configured for external access with path-based routing

## Next Steps

1. Review and customize `values.yaml` files for your environment
2. Create actual secrets (don't use template values!)
3. Deploy PostgreSQL or configure external database
4. Build Docker images
5. Deploy using Helm
6. Test the application
7. Set up monitoring and logging
8. Plan for production deployment (TLS, HPA, backups)

## Support and Documentation

- Helm Documentation: https://helm.sh/docs/
- Kubernetes Documentation: https://kubernetes.io/docs/
- FastAPI Documentation: https://fastapi.tiangolo.com/
- Next.js Documentation: https://nextjs.org/docs
