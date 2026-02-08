# Quick Start Guide - Todo App Kubernetes Deployment

## 🚀 5-Minute Deployment (Minikube)

### Prerequisites Check
```bash
kubectl version --client
helm version
minikube status
docker --version
```

### Step 1: Start Minikube (if not running)
```bash
minikube start
minikube addons enable ingress
```

### Step 2: Create Secrets
```bash
# Quick method with kubectl
kubectl create namespace todo-app

kubectl create secret generic todo-secrets \
  --from-literal=JWT_SECRET="$(openssl rand -base64 32)" \
  --from-literal=GEMINI_API_KEY='YOUR-GEMINI-API-KEY-HERE' \
  --namespace=todo-app
```

⚠️ **IMPORTANT:** Replace `YOUR-GEMINI-API-KEY-HERE` with your actual Gemini API key from https://makersuite.google.com/app/apikey

### Step 3: Deploy PostgreSQL
```bash
helm repo add bitnami https://charts.bitnami.com/bitnami
helm repo update

helm install postgres bitnami/postgresql \
  --namespace todo-app \
  --set auth.username=postgres \
  --set auth.password=postgres \
  --set auth.database=todo_db \
  --set primary.service.name=postgres-service
```

### Step 4: Build Docker Images
```bash
# Point Docker to Minikube
eval $(minikube docker-env)

# Build backend
cd backend
docker build -t todo-backend:latest .

# Build frontend
cd ../frontend
docker build -t todo-frontend:latest .
```

**Windows (PowerShell):**
```powershell
# Point Docker to Minikube
& minikube -p minikube docker-env --shell powershell | Invoke-Expression

# Build backend
cd backend
docker build -t todo-backend:latest .

# Build frontend
cd ../frontend
docker build -t todo-frontend:latest .
```

### Step 5: Deploy with Helm
```bash
# Deploy backend
helm install todo-backend ./charts/todo-backend --namespace todo-app

# Deploy frontend
helm install todo-frontend ./charts/todo-frontend --namespace todo-app
```

### Step 6: Configure Hosts File
```bash
# Get Minikube IP
minikube ip
# Example output: 192.168.49.2

# Add to hosts file:
# Linux/Mac: /etc/hosts
# Windows: C:\Windows\System32\drivers\etc\hosts
192.168.49.2 todo.local
```

### Step 7: Access Application
```
http://todo.local
```

---

## 🎯 Using Automated Scripts

### Windows
```batch
cd charts
deploy.bat setup
deploy.bat build
deploy.bat deploy
deploy.bat status
```

### Linux/Mac
```bash
cd charts
chmod +x deploy.sh
./deploy.sh setup
./deploy.sh build
./deploy.sh deploy
./deploy.sh status
```

---

## 📋 Verification Commands

### Check Everything
```bash
kubectl get all -n todo-app
```

### Check Secrets
```bash
kubectl get secret todo-secrets -n todo-app
kubectl describe secret todo-secrets -n todo-app
```

### Check Pods
```bash
kubectl get pods -n todo-app
kubectl logs -n todo-app -l app.kubernetes.io/name=todo-backend
kubectl logs -n todo-app -l app.kubernetes.io/name=todo-frontend
```

### Check Services
```bash
kubectl get svc -n todo-app
```

### Check Ingress
```bash
kubectl get ingress -n todo-app
kubectl describe ingress todo-frontend -n todo-app
```

### Test Health Endpoints
```bash
# Backend health
curl http://todo.local/api/health

# Frontend
curl http://todo.local
```

---

## 🔧 Common Issues & Fixes

### Issue: ImagePullBackOff
```bash
# Verify you built images in Minikube's Docker
eval $(minikube docker-env)
docker images | grep todo

# Rebuild if needed
docker build -t todo-backend:latest ./backend
docker build -t todo-frontend:latest ./frontend
```

### Issue: Secret Not Found
```bash
# Verify secret exists
kubectl get secret todo-secrets -n todo-app

# Recreate if needed
kubectl delete secret todo-secrets -n todo-app
kubectl create secret generic todo-secrets \
  --from-literal=JWT_SECRET="$(openssl rand -base64 32)" \
  --from-literal=GEMINI_API_KEY='your-key' \
  --namespace=todo-app
```

### Issue: Database Connection Error
```bash
# Check PostgreSQL is running
kubectl get pods -n todo-app | grep postgres

# Check logs
kubectl logs -n todo-app -l app.kubernetes.io/name=postgresql

# Verify backend can reach database
kubectl exec -n todo-app deployment/todo-backend -- \
  nc -zv postgres-service 5432
```

### Issue: Can't Access via Browser
```bash
# Verify Ingress is running
kubectl get pods -n ingress-nginx

# Check if ingress addon is enabled
minikube addons list | grep ingress

# Enable if needed
minikube addons enable ingress

# Verify hosts file has correct IP
minikube ip
# Add to /etc/hosts or C:\Windows\System32\drivers\etc\hosts
```

### Issue: Backend Logs Show Missing Environment Variables
```bash
# Check ConfigMap
kubectl get configmap todo-backend-config -n todo-app -o yaml

# Check if all variables are present
kubectl exec -n todo-app deployment/todo-backend -- env | sort

# If missing, upgrade Helm chart
helm upgrade todo-backend ./charts/todo-backend --namespace todo-app
```

---

## 🔄 Update & Restart

### Update Configuration
```bash
# Edit values.yaml
nano charts/todo-backend/values.yaml

# Upgrade deployment
helm upgrade todo-backend ./charts/todo-backend --namespace todo-app
```

### Restart Pods
```bash
kubectl rollout restart deployment/todo-backend -n todo-app
kubectl rollout restart deployment/todo-frontend -n todo-app
```

### Update Secrets
```bash
# Delete and recreate
kubectl delete secret todo-secrets -n todo-app
kubectl create secret generic todo-secrets \
  --from-literal=JWT_SECRET='new-secret' \
  --from-literal=GEMINI_API_KEY='new-key' \
  --namespace=todo-app

# Restart to pick up new secrets
kubectl rollout restart deployment/todo-backend -n todo-app
```

---

## 🗑️ Clean Up

### Uninstall Everything
```bash
# Using scripts
cd charts
./deploy.sh clean  # Linux/Mac
deploy.bat clean   # Windows

# Manual cleanup
helm uninstall todo-frontend -n todo-app
helm uninstall todo-backend -n todo-app
helm uninstall postgres -n todo-app
kubectl delete secret todo-secrets -n todo-app
kubectl delete namespace todo-app
```

---

## 📚 More Information

- **Detailed Guide:** See `DEPLOYMENT_GUIDE.md`
- **Changes Summary:** See `CHANGES_SUMMARY.md`
- **Secret Template:** See `todo-secrets-template.yaml`

---

## 🎯 Environment Variables Summary

### Required Secrets (create before deployment)
- `JWT_SECRET` - Minimum 32 characters
- `GEMINI_API_KEY` - From https://makersuite.google.com/app/apikey

### ConfigMap Variables (auto-configured)
- `DATABASE_URL` - PostgreSQL connection
- `APP_NAME` - Application name
- `LOG_LEVEL` - Logging level
- `CORS_ORIGINS` - Allowed origins
- `JWT_ALGORITHM` - JWT algorithm
- `JWT_AUDIENCE` - JWT audience
- `JWT_ISSUER` - JWT issuer
- `GEMINI_MODEL` - AI model name
- `ENVIRONMENT` - Environment mode

---

## 📞 Need Help?

1. Check pod logs: `kubectl logs -n todo-app <pod-name>`
2. Describe resources: `kubectl describe <resource> <name> -n todo-app`
3. Check events: `kubectl get events -n todo-app --sort-by='.lastTimestamp'`
4. Review `DEPLOYMENT_GUIDE.md` troubleshooting section

---

## ✅ Quick Checklist

- [ ] Minikube running
- [ ] Ingress addon enabled
- [ ] Namespace created
- [ ] Secrets created with real values
- [ ] PostgreSQL deployed
- [ ] Docker images built in Minikube
- [ ] Backend deployed
- [ ] Frontend deployed
- [ ] Hosts file updated
- [ ] Application accessible at http://todo.local

---

**Happy Deploying! 🚀**
