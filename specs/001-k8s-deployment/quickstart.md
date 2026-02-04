# Quickstart: Phase IV — Local Kubernetes Deployment

**Feature**: 001-k8s-deployment
**Date**: 2026-02-03

## Prerequisites

Before starting, ensure you have:

- [ ] Docker Desktop 4.53+ installed and running
- [ ] Minikube installed (`minikube version`)
- [ ] Helm v3.16+ installed (`helm version`)
- [ ] kubectl installed (`kubectl version`)
- [ ] Phase III frontend and backend code in `/frontend` and `/backend`

### Required Secrets (have these ready)
- `DATABASE_URL`: Your Neon PostgreSQL connection string
- `OPENAI_API_KEY`: Your OpenAI API key
- `BETTER_AUTH_SECRET`: The same secret used in Phase II/III

---

## Quick Deploy (All Steps)

```bash
# 1. Start Minikube
minikube start --driver=docker
minikube addons enable ingress

# 2. Configure Docker for Minikube
eval $(minikube docker-env)

# 3. Build Docker images
docker build -t todo-backend:latest ./backend
docker build -t todo-frontend:latest ./frontend

# 4. Create namespace and secret
kubectl create namespace todo-app
kubectl create secret generic todo-secrets -n todo-app \
  --from-literal=DATABASE_URL="YOUR_DATABASE_URL" \
  --from-literal=OPENAI_API_KEY="YOUR_OPENAI_KEY" \
  --from-literal=BETTER_AUTH_SECRET="YOUR_AUTH_SECRET"

# 5. Deploy with Helm
helm install todo-backend ./charts/todo-backend -n todo-app --wait
helm install todo-frontend ./charts/todo-frontend -n todo-app --wait

# 6. Get access URL
echo "Application URL: http://$(minikube ip)/"
echo "API Docs URL: http://$(minikube ip)/api/docs"
```

---

## Step-by-Step Guide

### Step 1: Start Minikube

```bash
# Start cluster with Docker driver
minikube start --driver=docker

# Verify cluster is running
minikube status
# Expected: host: Running, kubelet: Running, apiserver: Running
```

### Step 2: Enable Ingress Addon

```bash
minikube addons enable ingress

# Verify ingress controller is running (may take 30 seconds)
kubectl get pods -n ingress-nginx
# Expected: ingress-nginx-controller pod in Running state
```

### Step 3: Configure Docker Environment

```bash
# IMPORTANT: Run this in EVERY new terminal session
eval $(minikube docker-env)

# Verify configuration
docker info | grep "Name:"
# Expected: "Name: minikube" (not "docker-desktop")
```

### Step 4: Build Docker Images

```bash
# Build backend image
docker build -t todo-backend:latest ./backend

# Build frontend image
docker build -t todo-frontend:latest ./frontend

# Verify images are in Minikube
docker images | grep todo
# Expected: todo-backend:latest and todo-frontend:latest
```

### Step 5: Test Images Locally (Optional but Recommended)

```bash
# Test backend
docker run --rm -d -p 8000:8000 --name test-backend \
  -e DATABASE_URL="postgresql://test:test@localhost/test" \
  -e OPENAI_API_KEY="sk-test" \
  -e BETTER_AUTH_SECRET="test" \
  todo-backend:latest

curl http://localhost:8000/docs
docker stop test-backend

# Test frontend
docker run --rm -d -p 3000:3000 --name test-frontend todo-frontend:latest
curl http://localhost:3000
docker stop test-frontend
```

### Step 6: Create Kubernetes Namespace

```bash
kubectl create namespace todo-app

# Verify
kubectl get namespaces | grep todo-app
```

### Step 7: Create Kubernetes Secret

```bash
# Replace with your actual values
kubectl create secret generic todo-secrets \
  --namespace todo-app \
  --from-literal=DATABASE_URL="postgresql://user:pass@host/db?sslmode=require" \
  --from-literal=OPENAI_API_KEY="sk-your-actual-key" \
  --from-literal=BETTER_AUTH_SECRET="your-actual-secret"

# Verify (values are hidden)
kubectl get secret todo-secrets -n todo-app
```

### Step 8: Deploy Backend

```bash
# Install backend chart
helm install todo-backend ./charts/todo-backend \
  --namespace todo-app \
  --wait \
  --timeout 2m

# Verify pod is running
kubectl get pods -n todo-app -l app.kubernetes.io/name=todo-backend
# Expected: STATUS = Running, READY = 1/1
```

### Step 9: Deploy Frontend

```bash
# Install frontend chart (includes Ingress)
helm install todo-frontend ./charts/todo-frontend \
  --namespace todo-app \
  --wait \
  --timeout 2m

# Verify pod is running
kubectl get pods -n todo-app -l app.kubernetes.io/name=todo-frontend
# Expected: STATUS = Running, READY = 1/1
```

### Step 10: Verify Deployment

```bash
# Check all resources
kubectl get all -n todo-app

# Check Ingress has an address
kubectl get ingress -n todo-app
# Expected: ADDRESS column should show an IP

# Get the access URL
echo "Frontend: http://$(minikube ip)/"
echo "API Docs: http://$(minikube ip)/api/docs"
```

### Step 11: Access the Application

Open in browser:
- **Frontend**: `http://<minikube-ip>/`
- **API Docs**: `http://<minikube-ip>/api/docs`

Or use curl:
```bash
curl http://$(minikube ip)/
curl http://$(minikube ip)/api/docs
```

---

## Troubleshooting

### Pod not starting (CrashLoopBackOff)

```bash
# Check pod logs
kubectl logs -l app.kubernetes.io/name=todo-backend -n todo-app

# Check pod events
kubectl describe pod -l app.kubernetes.io/name=todo-backend -n todo-app
```

**Common causes**:
- Missing secret (check `kubectl get secret -n todo-app`)
- Invalid DATABASE_URL format
- Image not found (rebuild with `eval $(minikube docker-env)` first)

### Ingress has no address

```bash
# Check ingress controller
kubectl get pods -n ingress-nginx

# If not running, enable addon
minikube addons enable ingress

# Wait and check again
kubectl get ingress -n todo-app --watch
```

### "Image not found" error

```bash
# Ensure you're using Minikube's Docker
eval $(minikube docker-env)

# Rebuild images
docker build -t todo-backend:latest ./backend
docker build -t todo-frontend:latest ./frontend

# Restart pods to pick up new images
kubectl rollout restart deployment/todo-backend -n todo-app
kubectl rollout restart deployment/todo-frontend -n todo-app
```

### Cannot connect to application

```bash
# Check if services exist
kubectl get svc -n todo-app

# Check Ingress routing
kubectl describe ingress -n todo-app

# Try accessing via port-forward (bypasses Ingress)
kubectl port-forward svc/todo-frontend 3000:3000 -n todo-app
# Then access http://localhost:3000
```

---

## Cleanup

```bash
# Remove Helm releases
helm uninstall todo-frontend -n todo-app
helm uninstall todo-backend -n todo-app

# Remove secret
kubectl delete secret todo-secrets -n todo-app

# Remove namespace (deletes everything in it)
kubectl delete namespace todo-app

# Stop Minikube (optional)
minikube stop
```

---

## Verification Checklist

- [ ] `minikube status` shows Running
- [ ] `kubectl get pods -n todo-app` shows 2 pods Running
- [ ] `kubectl get ingress -n todo-app` shows ADDRESS assigned
- [ ] `curl http://$(minikube ip)/` returns HTML
- [ ] `curl http://$(minikube ip)/api/docs` returns Swagger UI
- [ ] Chatbot can create and list tasks
