# Minikube Deploy Skill - Phase IV

## Purpose
This skill provides a complete guide for deploying the Todo App to Minikube, including pre-deployment checklist, step-by-step deployment order, access configuration, and comprehensive troubleshooting.

---

## Pre-Deployment Checklist

### 1. Minikube Status

```bash
# Check Minikube is running
minikube status

# Expected output:
# minikube
# type: Control Plane
# host: Running
# kubelet: Running
# apiserver: Running
# kubeconfig: Configured

# If not running, start it:
minikube start --driver=docker --memory=4096 --cpus=2
```

### 2. Enable Required Addons

```bash
# Enable ingress controller (REQUIRED for routing)
minikube addons enable ingress

# Verify ingress is running
kubectl get pods -n ingress-nginx

# Enable metrics (optional but useful)
minikube addons enable metrics-server
```

### 3. Docker Environment

```bash
# CRITICAL: Point Docker CLI to Minikube's Docker daemon
# Windows PowerShell:
& minikube -p minikube docker-env --shell powershell | Invoke-Expression

# Linux/macOS:
eval $(minikube docker-env)

# Verify connection
docker info | grep -i name
# Should show "minikube" not "docker-desktop"
```

### 4. Images Built in Minikube

```bash
# Verify images exist in Minikube's Docker
docker images | grep todo

# Expected:
# todo-frontend   latest    abc123    ...
# todo-backend    latest    def456    ...

# If missing, rebuild with Minikube Docker:
eval $(minikube docker-env)
docker build -t todo-frontend:latest --build-arg NEXT_PUBLIC_API_URL=http://todo-backend:8000 ./frontend
docker build -t todo-backend:latest ./backend
```

### 5. Helm Charts Ready

```bash
# Lint charts before deploying
helm lint ./helm/todo-frontend
helm lint ./helm/todo-backend

# Verify values.yaml has imagePullPolicy: Never
grep -r "pullPolicy" ./helm/*/values.yaml
```

### 6. Namespace (Optional)

```bash
# Create dedicated namespace (optional)
kubectl create namespace todo-app

# Set as default context
kubectl config set-context --current --namespace=todo-app
```

---

## Step-by-Step Deployment Order

### Step 1: Create Secrets (Before Helm Install)

```bash
# Create backend secrets
kubectl create secret generic todo-backend-secret \
  --from-literal=JWT_SECRET=$(openssl rand -hex 32) \
  --from-literal=DATABASE_PASSWORD=secure-password

# Verify secret created
kubectl get secrets
```

### Step 2: Deploy Backend First

```bash
# Install backend chart
helm install todo-backend ./helm/todo-backend

# Wait for backend to be ready
kubectl rollout status deployment/todo-backend --timeout=120s

# Verify backend pod is running
kubectl get pods -l app.kubernetes.io/name=todo-backend

# Check backend logs
kubectl logs -l app.kubernetes.io/name=todo-backend --tail=50
```

### Step 3: Verify Backend Service

```bash
# Check service is created
kubectl get svc todo-backend

# Test backend internally (port-forward)
kubectl port-forward svc/todo-backend 8000:8000 &

# Test health endpoint
curl http://localhost:8000/health

# Kill port-forward
pkill -f "port-forward.*8000"
```

### Step 4: Deploy Frontend

```bash
# Install frontend chart
helm install todo-frontend ./helm/todo-frontend

# Wait for frontend to be ready
kubectl rollout status deployment/todo-frontend --timeout=120s

# Verify frontend pod is running
kubectl get pods -l app.kubernetes.io/name=todo-frontend

# Check frontend logs
kubectl logs -l app.kubernetes.io/name=todo-frontend --tail=50
```

### Step 5: Verify Services

```bash
# List all services
kubectl get svc

# Expected output:
# NAME            TYPE        CLUSTER-IP      PORT(S)
# todo-backend    ClusterIP   10.x.x.x        8000/TCP
# todo-frontend   ClusterIP   10.x.x.x        80/TCP
```

### Step 6: Verify Ingress

```bash
# Check ingress resources
kubectl get ingress

# Expected output:
# NAME            CLASS   HOSTS        ADDRESS        PORTS
# todo-backend    nginx   todo.local   192.168.x.x    80
# todo-frontend   nginx   todo.local   192.168.x.x    80

# Describe ingress for details
kubectl describe ingress todo-frontend
kubectl describe ingress todo-backend
```

### Step 7: Configure Host Entry

```bash
# Get Minikube IP
minikube ip
# Example: 192.168.49.2

# Add to hosts file:
# Windows (run as Administrator):
notepad C:\Windows\System32\drivers\etc\hosts

# Linux/macOS:
sudo nano /etc/hosts

# Add this line (use your actual minikube ip):
192.168.49.2  todo.local
```

### Step 8: Access the Application

```bash
# Open in browser
# Frontend: http://todo.local
# Backend API: http://todo.local/api/health
# Backend Docs: http://todo.local/api/docs

# Or use curl
curl http://todo.local
curl http://todo.local/api/health
```

---

## Accessing the App via Minikube IP

### Method 1: Ingress (Recommended)

```bash
# Get Minikube IP
MINIKUBE_IP=$(minikube ip)

# Add hosts entry
echo "$MINIKUBE_IP todo.local" | sudo tee -a /etc/hosts

# Access via hostname
curl http://todo.local
```

### Method 2: Minikube Service Command

```bash
# Open frontend in browser directly
minikube service todo-frontend --url

# Open backend
minikube service todo-backend --url
```

### Method 3: Port Forwarding

```bash
# Forward frontend
kubectl port-forward svc/todo-frontend 3000:80 &

# Forward backend
kubectl port-forward svc/todo-backend 8000:8000 &

# Access locally
curl http://localhost:3000
curl http://localhost:8000/health
```

### Method 4: Minikube Tunnel (LoadBalancer Services)

```bash
# If using LoadBalancer service type
minikube tunnel

# Keep running in separate terminal
# Services will get external IPs
```

---

## Full Troubleshooting Guide

### ImagePullBackOff

**Symptom:**
```
kubectl get pods
NAME                           READY   STATUS             RESTARTS   AGE
todo-frontend-xxx              0/1     ImagePullBackOff   0          1m
```

**Causes & Fixes:**

1. **Image not in Minikube's Docker**
   ```bash
   # Check if image exists
   eval $(minikube docker-env)
   docker images | grep todo-frontend

   # If missing, rebuild
   docker build -t todo-frontend:latest ./frontend
   ```

2. **Wrong imagePullPolicy**
   ```bash
   # Check current policy
   kubectl get deployment todo-frontend -o jsonpath='{.spec.template.spec.containers[0].imagePullPolicy}'

   # Must be "Never" for local images
   # Fix in values.yaml:
   # image:
   #   pullPolicy: Never

   # Then upgrade
   helm upgrade todo-frontend ./helm/todo-frontend
   ```

3. **Image tag mismatch**
   ```bash
   # Check expected tag
   kubectl get deployment todo-frontend -o jsonpath='{.spec.template.spec.containers[0].image}'

   # Check actual tags
   docker images | grep todo

   # Rebuild with correct tag or update values.yaml
   ```

---

### CrashLoopBackOff

**Symptom:**
```
kubectl get pods
NAME                           READY   STATUS             RESTARTS   AGE
todo-backend-xxx               0/1     CrashLoopBackOff   5          3m
```

**Diagnosis:**
```bash
# Check pod logs
kubectl logs todo-backend-xxx --previous

# Describe pod for events
kubectl describe pod todo-backend-xxx
```

**Common Causes & Fixes:**

1. **Missing environment variables**
   ```bash
   # Check configmap
   kubectl get configmap todo-backend-config -o yaml

   # Check if all required vars are present
   # Fix in values.yaml or configmap template
   ```

2. **Database connection failure**
   ```bash
   # Check DATABASE_URL in configmap
   kubectl get configmap todo-backend-config -o jsonpath='{.data.DATABASE_URL}'

   # For SQLite, ensure path is writable
   # For external DB, check connectivity
   ```

3. **Port already in use (unlikely in K8s)**
   ```bash
   # Check container port configuration
   kubectl get deployment todo-backend -o jsonpath='{.spec.template.spec.containers[0].ports}'
   ```

4. **Application error**
   ```bash
   # Shell into a debug container
   kubectl run debug --image=python:3.11-slim --rm -it -- bash

   # Test application startup manually
   ```

5. **Missing dependencies**
   ```bash
   # Check if all files copied correctly
   kubectl exec -it todo-backend-xxx -- ls -la /app
   ```

---

### Pending Pods

**Symptom:**
```
kubectl get pods
NAME                           READY   STATUS    RESTARTS   AGE
todo-frontend-xxx              0/1     Pending   0          5m
```

**Diagnosis:**
```bash
# Describe pod to see why it's pending
kubectl describe pod todo-frontend-xxx

# Look for Events section at bottom
```

**Common Causes & Fixes:**

1. **Insufficient resources**
   ```
   # Event: "Insufficient cpu" or "Insufficient memory"

   # Check node resources
   kubectl describe node minikube | grep -A 5 "Allocated resources"

   # Fix: Reduce resource requests in values.yaml
   resources:
     requests:
       cpu: 50m      # Reduce from 100m
       memory: 64Mi  # Reduce from 128Mi
   ```

2. **No nodes available**
   ```bash
   # Check node status
   kubectl get nodes

   # If NotReady, check minikube
   minikube status
   minikube start
   ```

3. **PVC not bound (if using persistent volumes)**
   ```bash
   # Check PVC status
   kubectl get pvc

   # If Pending, check storage class
   kubectl get storageclass
   ```

4. **Node selector/affinity mismatch**
   ```bash
   # Check if nodeSelector matches
   kubectl get deployment todo-frontend -o jsonpath='{.spec.template.spec.nodeSelector}'

   # Remove or fix nodeSelector in values.yaml
   ```

---

### 404 on Ingress

**Symptom:**
```bash
curl http://todo.local
# 404 Not Found
```

**Diagnosis:**
```bash
# Check ingress configuration
kubectl get ingress -o wide
kubectl describe ingress todo-frontend

# Check ingress controller is running
kubectl get pods -n ingress-nginx
```

**Common Causes & Fixes:**

1. **Ingress controller not enabled**
   ```bash
   # Enable ingress addon
   minikube addons enable ingress

   # Wait for controller to start
   kubectl wait --namespace ingress-nginx \
     --for=condition=ready pod \
     --selector=app.kubernetes.io/component=controller \
     --timeout=120s
   ```

2. **Wrong host in hosts file**
   ```bash
   # Verify minikube IP
   minikube ip

   # Check hosts file matches
   cat /etc/hosts | grep todo

   # Update if different
   ```

3. **Service not found**
   ```bash
   # Check service exists
   kubectl get svc todo-frontend

   # Check service has endpoints
   kubectl get endpoints todo-frontend

   # If no endpoints, pods aren't matching selector
   kubectl get pods --show-labels | grep todo
   ```

4. **Wrong path configuration**
   ```bash
   # Check ingress paths
   kubectl get ingress todo-frontend -o jsonpath='{.spec.rules[0].http.paths}'

   # Ensure path matches your request
   ```

5. **Backend service name mismatch**
   ```bash
   # Check ingress backend
   kubectl describe ingress todo-frontend | grep -A 3 "Rules"

   # Ensure service name matches
   kubectl get svc
   ```

---

### Frontend Not Reaching Backend

**Symptom:**
- Frontend loads but API calls fail
- Network errors in browser console
- "Failed to fetch" errors

**Diagnosis:**
```bash
# Check frontend configmap
kubectl get configmap todo-frontend-config -o yaml

# Verify NEXT_PUBLIC_API_URL
kubectl exec -it todo-frontend-xxx -- env | grep API

# Test backend from frontend pod
kubectl exec -it todo-frontend-xxx -- wget -qO- http://todo-backend:8000/health
```

**Common Causes & Fixes:**

1. **Wrong API URL in frontend build**
   ```bash
   # NEXT_PUBLIC_ vars are baked in at build time!
   # Check what was used during build

   # Rebuild frontend with correct URL
   eval $(minikube docker-env)
   docker build \
     --build-arg NEXT_PUBLIC_API_URL=http://todo-backend:8000 \
     -t todo-frontend:latest \
     ./frontend

   # Restart deployment
   kubectl rollout restart deployment/todo-frontend
   ```

2. **Backend service not accessible**
   ```bash
   # Check backend service
   kubectl get svc todo-backend

   # Check backend has endpoints
   kubectl get endpoints todo-backend

   # Test DNS resolution
   kubectl run test --image=busybox --rm -it -- nslookup todo-backend
   ```

3. **CORS blocking requests**
   ```bash
   # Check backend CORS configuration
   kubectl get configmap todo-backend-config -o jsonpath='{.data.CORS_ORIGINS}'

   # Should include frontend origin
   # Update in values.yaml:
   config:
     corsOrigins: "http://todo.local,http://localhost:3000"
   ```

4. **Network policy blocking traffic**
   ```bash
   # Check for network policies
   kubectl get networkpolicy

   # If present, ensure they allow frontend->backend traffic
   ```

5. **Ingress rewrite issues**
   ```bash
   # If using /api path, check rewrite annotation
   kubectl describe ingress todo-backend | grep rewrite

   # Should have:
   # nginx.ingress.kubernetes.io/rewrite-target: /$2
   ```

---

## Quick Diagnostic Commands

```bash
# === Cluster Status ===
minikube status
kubectl cluster-info
kubectl get nodes

# === All Resources ===
kubectl get all

# === Pods ===
kubectl get pods -o wide
kubectl describe pod <pod-name>
kubectl logs <pod-name> --tail=100
kubectl logs <pod-name> --previous  # Previous crash logs

# === Services ===
kubectl get svc
kubectl get endpoints
kubectl describe svc <service-name>

# === Ingress ===
kubectl get ingress
kubectl describe ingress <ingress-name>
kubectl get pods -n ingress-nginx

# === ConfigMaps & Secrets ===
kubectl get configmap
kubectl get secrets
kubectl describe configmap <name>

# === Events (Cluster-wide) ===
kubectl get events --sort-by='.lastTimestamp'

# === Resource Usage ===
kubectl top pods
kubectl top nodes

# === Shell into Pod ===
kubectl exec -it <pod-name> -- /bin/sh

# === Port Forward ===
kubectl port-forward svc/<service> <local>:<remote>
```

---

## Reset and Redeploy

If things are completely broken:

```bash
# Uninstall charts
helm uninstall todo-frontend
helm uninstall todo-backend

# Delete all resources in namespace
kubectl delete all --all

# Delete configmaps and secrets
kubectl delete configmap --all
kubectl delete secret --all

# Optional: Delete and recreate namespace
kubectl delete namespace todo-app
kubectl create namespace todo-app

# Verify clean slate
kubectl get all

# Rebuild images
eval $(minikube docker-env)
docker build -t todo-backend:latest ./backend
docker build -t todo-frontend:latest --build-arg NEXT_PUBLIC_API_URL=http://todo-backend:8000 ./frontend

# Redeploy
kubectl create secret generic todo-backend-secret --from-literal=JWT_SECRET=$(openssl rand -hex 32)
helm install todo-backend ./helm/todo-backend
helm install todo-frontend ./helm/todo-frontend
```

---

## Deployment Checklist Summary

- [ ] `minikube status` shows Running
- [ ] `minikube addons enable ingress` completed
- [ ] `eval $(minikube docker-env)` executed
- [ ] Docker images built in Minikube's Docker
- [ ] `docker images | grep todo` shows both images
- [ ] `imagePullPolicy: Never` in values.yaml
- [ ] Secrets created before helm install
- [ ] Backend deployed and healthy first
- [ ] Frontend deployed after backend
- [ ] Ingress controller running (`kubectl get pods -n ingress-nginx`)
- [ ] Hosts file updated with minikube IP
- [ ] `curl http://todo.local` returns frontend
- [ ] `curl http://todo.local/api/health` returns backend health
