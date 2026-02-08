# Quick Deployment Guide

## ⚡ Quick Deploy (5 minutes)

### Step 1: Verify Prerequisites

```bash
# Check Minikube is running
minikube status

# Check images are loaded
minikube image ls | grep todo

# Expected output:
# docker.io/library/todo_backend:latest
# docker.io/library/todo-frontend:latest
```

If images not found, load them:
```bash
minikube image load todo_backend:latest
minikube image load todo-frontend:latest
```

### Step 2: Deploy with Helm

```bash
# Navigate to helm directory
cd helm

# Deploy the application
helm install todo-app ./todo-app -f ./todo-app/values-production.yaml

# Wait for pods to be ready (2-3 minutes)
kubectl get pods -w
```

### Step 3: Access the Application

```bash
# Get frontend URL
minikube service todo-app-frontend --url

# Or manually:
minikube ip  # Get IP
# Then open: http://<minikube-ip>:30080
```

### Step 4: Verify Deployment

```bash
# Check all pods are running
kubectl get pods

# Expected output:
# NAME                                READY   STATUS
# todo-app-backend-xxxxx              1/1     Running
# todo-app-backend-xxxxx              1/1     Running
# todo-app-frontend-xxxxx             1/1     Running
# todo-app-frontend-xxxxx             1/1     Running

# Check services
kubectl get services

# Test backend health
kubectl run test --image=curlimages/curl --rm -it --restart=Never -- \
  curl http://todo-app-backend:8000/health

# Should return: {"status":"healthy","version":"1.0.0"}
```

## 🔄 Update Deployment

```bash
# Update after code changes
helm upgrade todo-app ./todo-app -f ./todo-app/values-production.yaml

# Force pod restart
kubectl rollout restart deployment todo-app-backend
kubectl rollout restart deployment todo-app-frontend
```

## 🗑️ Clean Up

```bash
# Uninstall application
helm uninstall todo-app

# Verify cleanup
kubectl get pods
```

## 📝 Common Commands

```bash
# View logs
kubectl logs -l app=todo-backend --tail=50
kubectl logs -l app=todo-frontend --tail=50

# Scale deployments
kubectl scale deployment todo-app-backend --replicas=3
kubectl scale deployment todo-app-frontend --replicas=3

# Check resource usage
kubectl top pods

# Get detailed status
helm status todo-app
```

## 🐛 Troubleshooting

### Pods Not Ready

```bash
# Check pod details
kubectl describe pod <pod-name>

# Check logs
kubectl logs <pod-name> --previous

# Common issues:
# 1. Images not loaded → minikube image load
# 2. Secrets incorrect → Update values-production.yaml
# 3. Probes timing out → Pods still starting, wait 2-3 min
```

### Cannot Access Frontend

```bash
# Check service
kubectl get svc todo-app-frontend

# Verify NodePort (should be 30080)
kubectl describe svc todo-app-frontend

# Get URL again
minikube service todo-app-frontend --url
```

### Backend Connection Issues

```bash
# Test backend from within cluster
kubectl run test --image=curlimages/curl --rm -it --restart=Never -- \
  curl http://todo-app-backend:8000/health

# Check backend logs
kubectl logs -l app=todo-backend --tail=100
```

## 🎯 Production Checklist

Before deploying to production:

- [ ] Update secrets in `values-production.yaml`
- [ ] Review resource limits in `values.yaml`
- [ ] Test with `helm install --dry-run --debug`
- [ ] Verify health endpoints work
- [ ] Check pod logs for errors
- [ ] Test frontend can reach backend
- [ ] Verify database connectivity
- [ ] Test scaling (increase replicas)
- [ ] Review security settings
- [ ] Set up monitoring/alerting

## 📊 Architecture

```
┌─────────────────┐
│  External User  │
└────────┬────────┘
         │
         ▼
┌─────────────────┐
│   NodePort      │  Port 30080
│  (Frontend SVC) │
└────────┬────────┘
         │
         ▼
┌─────────────────┐
│ Frontend Pods   │  2 replicas
│  (Next.js)      │  Port 3000
└────────┬────────┘
         │
         │ Kubernetes Service DNS
         │ http://todo-app-backend:8000
         ▼
┌─────────────────┐
│   ClusterIP     │
│  (Backend SVC)  │
└────────┬────────┘
         │
         ▼
┌─────────────────┐
│  Backend Pods   │  2 replicas
│  (FastAPI)      │  Port 8000
└────────┬────────┘
         │
         ▼
┌─────────────────┐
│  PostgreSQL DB  │  External (Neon)
└─────────────────┘
```

## 🚀 Next Steps

1. **Set up Ingress** for proper domain routing
2. **Add HPA** (Horizontal Pod Autoscaler) for auto-scaling
3. **Implement monitoring** with Prometheus/Grafana
4. **Set up CI/CD** for automated deployments
5. **Add cert-manager** for TLS certificates
6. **Implement GitOps** with ArgoCD or Flux
