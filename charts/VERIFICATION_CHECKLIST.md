# Helm Chart Verification Checklist

Use this checklist to verify your Helm charts are properly configured and deployed.

## 📋 Pre-Deployment Verification

### Configuration Files

- [ ] **Backend Chart.yaml exists**
  ```bash
  ls charts/todo-backend/Chart.yaml
  ```

- [ ] **Frontend Chart.yaml exists**
  ```bash
  ls charts/todo-frontend/Chart.yaml
  ```

- [ ] **Backend values.yaml has PostgreSQL URL**
  ```bash
  grep "postgresql://" charts/todo-backend/values.yaml
  ```

- [ ] **Backend values.yaml has all config variables**
  ```bash
  grep -E "(appName|jwtAlgorithm|geminiModel)" charts/todo-backend/values.yaml
  ```

- [ ] **Frontend values.yaml has correct API URL**
  ```bash
  grep "todo-backend.todo-app.svc.cluster.local" charts/todo-frontend/values.yaml
  ```

### Template Files

- [ ] **Backend ConfigMap has all variables**
  ```bash
  grep -E "(APP_NAME|JWT_ALGORITHM|GEMINI_MODEL)" charts/todo-backend/templates/configmap.yaml
  ```

- [ ] **Backend Deployment references Secret**
  ```bash
  grep "secretRef" charts/todo-backend/templates/deployment.yaml
  ```

- [ ] **Frontend Ingress exists**
  ```bash
  ls charts/todo-frontend/templates/ingress.yaml
  ```

### Documentation

- [ ] **README.md exists**
  ```bash
  ls charts/README.md
  ```

- [ ] **QUICK_START.md exists**
  ```bash
  ls charts/QUICK_START.md
  ```

- [ ] **DEPLOYMENT_GUIDE.md exists**
  ```bash
  ls charts/DEPLOYMENT_GUIDE.md
  ```

- [ ] **Secret template exists**
  ```bash
  ls charts/todo-secrets-template.yaml
  ```

- [ ] **Deployment scripts exist**
  ```bash
  ls charts/deploy.sh charts/deploy.bat
  ```

---

## 🚀 Deployment Verification

### Prerequisites

- [ ] **kubectl is installed**
  ```bash
  kubectl version --client
  ```
  Expected: Version info displayed

- [ ] **helm is installed**
  ```bash
  helm version
  ```
  Expected: Version v3.x.x

- [ ] **Minikube is running**
  ```bash
  minikube status
  ```
  Expected: host, kubelet, apiserver running

- [ ] **Docker is available**
  ```bash
  docker --version
  ```
  Expected: Version info displayed

- [ ] **Ingress addon enabled**
  ```bash
  minikube addons list | grep "ingress "
  ```
  Expected: ingress | default | enabled

### Namespace Setup

- [ ] **Namespace created**
  ```bash
  kubectl get namespace todo-app
  ```
  Expected: todo-app Active

### Secrets Created

- [ ] **Secret exists**
  ```bash
  kubectl get secret todo-secrets -n todo-app
  ```
  Expected: todo-secrets Opaque 2

- [ ] **Secret has JWT_SECRET**
  ```bash
  kubectl get secret todo-secrets -n todo-app -o jsonpath='{.data.JWT_SECRET}' | base64 -d | wc -c
  ```
  Expected: >= 32 characters

- [ ] **Secret has GEMINI_API_KEY**
  ```bash
  kubectl get secret todo-secrets -n todo-app -o jsonpath='{.data.GEMINI_API_KEY}' | base64 -d
  ```
  Expected: Your actual API key (not the default)

### Database Deployed

- [ ] **PostgreSQL pod running**
  ```bash
  kubectl get pods -n todo-app -l app.kubernetes.io/name=postgresql
  ```
  Expected: Pod in Running state

- [ ] **PostgreSQL service exists**
  ```bash
  kubectl get svc postgres-service -n todo-app
  ```
  Expected: Service on port 5432

- [ ] **Can connect to PostgreSQL**
  ```bash
  kubectl exec -n todo-app -it $(kubectl get pod -n todo-app -l app.kubernetes.io/name=postgresql -o jsonpath='{.items[0].metadata.name}') -- psql -U postgres -d todo_db -c "SELECT 1;"
  ```
  Expected: Returns 1

### Docker Images Built

- [ ] **Docker environment set to Minikube**
  ```bash
  eval $(minikube docker-env) && echo "Docker environment configured"
  ```
  Expected: Message displayed

- [ ] **Backend image exists**
  ```bash
  docker images | grep todo-backend | grep latest
  ```
  Expected: todo-backend latest ...

- [ ] **Frontend image exists**
  ```bash
  docker images | grep todo-frontend | grep latest
  ```
  Expected: todo-frontend latest ...

### Backend Deployed

- [ ] **Backend Helm release installed**
  ```bash
  helm list -n todo-app | grep todo-backend
  ```
  Expected: todo-backend deployed

- [ ] **Backend ConfigMap created**
  ```bash
  kubectl get configmap todo-backend-config -n todo-app
  ```
  Expected: ConfigMap exists

- [ ] **Backend Deployment exists**
  ```bash
  kubectl get deployment todo-backend -n todo-app
  ```
  Expected: Deployment with 1/1 ready

- [ ] **Backend Pod running**
  ```bash
  kubectl get pods -n todo-app -l app.kubernetes.io/name=todo-backend
  ```
  Expected: Pod in Running state, READY 1/1

- [ ] **Backend Service exists**
  ```bash
  kubectl get svc todo-backend -n todo-app
  ```
  Expected: ClusterIP service on port 8000

- [ ] **Backend environment variables loaded**
  ```bash
  kubectl exec -n todo-app deployment/todo-backend -- env | grep -E "(DATABASE_URL|JWT_SECRET|GEMINI_API_KEY)"
  ```
  Expected: All three variables present

- [ ] **Backend health check passes**
  ```bash
  kubectl exec -n todo-app deployment/todo-backend -- curl -f http://localhost:8000/health
  ```
  Expected: {"status":"healthy"}

- [ ] **Backend logs show no errors**
  ```bash
  kubectl logs -n todo-app -l app.kubernetes.io/name=todo-backend --tail=20
  ```
  Expected: No ERROR or CRITICAL level logs

### Frontend Deployed

- [ ] **Frontend Helm release installed**
  ```bash
  helm list -n todo-app | grep todo-frontend
  ```
  Expected: todo-frontend deployed

- [ ] **Frontend ConfigMap created**
  ```bash
  kubectl get configmap todo-frontend-config -n todo-app
  ```
  Expected: ConfigMap exists

- [ ] **Frontend Deployment exists**
  ```bash
  kubectl get deployment todo-frontend -n todo-app
  ```
  Expected: Deployment with 1/1 ready

- [ ] **Frontend Pod running**
  ```bash
  kubectl get pods -n todo-app -l app.kubernetes.io/name=todo-frontend
  ```
  Expected: Pod in Running state, READY 1/1

- [ ] **Frontend Service exists**
  ```bash
  kubectl get svc todo-frontend -n todo-app
  ```
  Expected: ClusterIP service on port 3000

- [ ] **Frontend environment variables loaded**
  ```bash
  kubectl exec -n todo-app deployment/todo-frontend -- env | grep NEXT_PUBLIC_API_URL
  ```
  Expected: NEXT_PUBLIC_API_URL=http://todo-backend.todo-app.svc.cluster.local:8000

- [ ] **Frontend logs show no errors**
  ```bash
  kubectl logs -n todo-app -l app.kubernetes.io/name=todo-frontend --tail=20
  ```
  Expected: No error messages

### Ingress Configuration

- [ ] **Ingress controller running**
  ```bash
  kubectl get pods -n ingress-nginx
  ```
  Expected: ingress-nginx-controller pod running

- [ ] **Ingress resource created**
  ```bash
  kubectl get ingress todo-frontend -n todo-app
  ```
  Expected: Ingress with todo.local host

- [ ] **Ingress has correct paths**
  ```bash
  kubectl describe ingress todo-frontend -n todo-app | grep -E "Path:|Backend:"
  ```
  Expected: Paths for / and /api

### Network Connectivity

- [ ] **Frontend can reach backend**
  ```bash
  kubectl exec -n todo-app deployment/todo-frontend -- wget -O- http://todo-backend:8000/health
  ```
  Expected: {"status":"healthy"}

- [ ] **Backend can reach database**
  ```bash
  kubectl exec -n todo-app deployment/todo-backend -- nc -zv postgres-service 5432
  ```
  Expected: Connection successful

### External Access

- [ ] **Minikube IP obtained**
  ```bash
  minikube ip
  ```
  Expected: IP address (e.g., 192.168.49.2)

- [ ] **Hosts file updated**
  ```bash
  # Linux/Mac
  grep "todo.local" /etc/hosts

  # Windows (run as admin)
  findstr "todo.local" C:\Windows\System32\drivers\etc\hosts
  ```
  Expected: <minikube-ip> todo.local

- [ ] **Frontend accessible externally**
  ```bash
  curl -I http://todo.local
  ```
  Expected: HTTP 200 OK

- [ ] **Backend API accessible via Ingress**
  ```bash
  curl http://todo.local/api/health
  ```
  Expected: {"status":"healthy"}

- [ ] **Browser access works**
  - Open: http://todo.local
  - Expected: Todo application loads

---

## 🔍 Post-Deployment Validation

### Application Functionality

- [ ] **Frontend loads in browser**
  - URL: http://todo.local
  - Expected: Application UI visible

- [ ] **Can access login page**
  - Expected: Login form displayed

- [ ] **Backend API responds**
  ```bash
  curl http://todo.local/api/docs
  ```
  Expected: Swagger/OpenAPI documentation

- [ ] **Database connection working**
  - Check backend logs for successful DB connection
  - No connection errors in logs

### Resource Health

- [ ] **All pods healthy**
  ```bash
  kubectl get pods -n todo-app
  ```
  Expected: All pods Running, READY 1/1

- [ ] **No pod restarts**
  ```bash
  kubectl get pods -n todo-app -o wide
  ```
  Expected: RESTARTS column shows 0 for all pods

- [ ] **Resource usage acceptable**
  ```bash
  kubectl top pods -n todo-app
  ```
  Expected: CPU and Memory within limits

### Configuration Validation

- [ ] **ConfigMaps have correct values**
  ```bash
  kubectl get configmap todo-backend-config -n todo-app -o yaml
  ```
  Expected: All required environment variables present

- [ ] **Secrets properly referenced**
  ```bash
  kubectl get deployment todo-backend -n todo-app -o yaml | grep -A 5 secretRef
  ```
  Expected: References todo-secrets

- [ ] **Image pull policy correct**
  ```bash
  kubectl get deployment -n todo-app -o yaml | grep imagePullPolicy
  ```
  Expected: imagePullPolicy: Never (for Minikube)

### Logs Check

- [ ] **Backend logs clean**
  ```bash
  kubectl logs -n todo-app -l app.kubernetes.io/name=todo-backend --tail=50 | grep -i error
  ```
  Expected: No errors (empty output)

- [ ] **Frontend logs clean**
  ```bash
  kubectl logs -n todo-app -l app.kubernetes.io/name=todo-frontend --tail=50 | grep -i error
  ```
  Expected: No errors (empty output)

- [ ] **PostgreSQL logs clean**
  ```bash
  kubectl logs -n todo-app -l app.kubernetes.io/name=postgresql --tail=50 | grep -i error
  ```
  Expected: No critical errors

---

## 🎯 Feature Testing

### Backend Features

- [ ] **Health endpoint works**
  ```bash
  curl http://todo.local/api/health
  ```
  Expected: {"status":"healthy"}

- [ ] **OpenAPI docs accessible**
  ```bash
  curl -I http://todo.local/api/docs
  ```
  Expected: HTTP 200 OK

- [ ] **CORS headers present**
  ```bash
  curl -I -H "Origin: http://todo.local" http://todo.local/api/health
  ```
  Expected: Access-Control-Allow-Origin header

### Frontend Features

- [ ] **Static assets load**
  - Check browser console for 404 errors
  - Expected: No missing resources

- [ ] **API calls work**
  - Check browser Network tab
  - Expected: Successful API requests to /api/*

### Authentication

- [ ] **JWT configuration loaded**
  ```bash
  kubectl exec -n todo-app deployment/todo-backend -- env | grep JWT_
  ```
  Expected: JWT_SECRET, JWT_ALGORITHM, JWT_AUDIENCE, JWT_ISSUER

### AI Chatbot

- [ ] **Gemini API key configured**
  ```bash
  kubectl get secret todo-secrets -n todo-app -o jsonpath='{.data.GEMINI_API_KEY}' | base64 -d | wc -c
  ```
  Expected: Non-zero length (actual API key)

- [ ] **Gemini model configured**
  ```bash
  kubectl exec -n todo-app deployment/todo-backend -- env | grep GEMINI_MODEL
  ```
  Expected: GEMINI_MODEL=gemini-2.0-flash

---

## 📊 Monitoring & Observability

### Events

- [ ] **No warning events**
  ```bash
  kubectl get events -n todo-app --sort-by='.lastTimestamp' | grep Warning
  ```
  Expected: No recent warnings

### Describe Resources

- [ ] **Backend deployment healthy**
  ```bash
  kubectl describe deployment todo-backend -n todo-app | grep -A 5 Conditions
  ```
  Expected: Available=True, Progressing=True

- [ ] **Frontend deployment healthy**
  ```bash
  kubectl describe deployment todo-frontend -n todo-app | grep -A 5 Conditions
  ```
  Expected: Available=True, Progressing=True

---

## 🔧 Troubleshooting Quick Reference

### If Backend Pod Not Starting

1. Check logs: `kubectl logs -n todo-app -l app.kubernetes.io/name=todo-backend`
2. Check events: `kubectl describe pod -n todo-app -l app.kubernetes.io/name=todo-backend`
3. Verify secrets exist: `kubectl get secret todo-secrets -n todo-app`
4. Verify ConfigMap: `kubectl get configmap todo-backend-config -n todo-app -o yaml`

### If Frontend Pod Not Starting

1. Check logs: `kubectl logs -n todo-app -l app.kubernetes.io/name=todo-frontend`
2. Check events: `kubectl describe pod -n todo-app -l app.kubernetes.io/name=todo-frontend`
3. Verify ConfigMap: `kubectl get configmap todo-frontend-config -n todo-app -o yaml`

### If ImagePullBackOff Error

1. Verify Docker images built in Minikube: `eval $(minikube docker-env) && docker images | grep todo`
2. Check imagePullPolicy is Never: `kubectl get deployment -n todo-app -o yaml | grep imagePullPolicy`
3. Rebuild images if needed

### If Database Connection Fails

1. Check PostgreSQL is running: `kubectl get pods -n todo-app -l app.kubernetes.io/name=postgresql`
2. Test connection: `kubectl exec -n todo-app deployment/todo-backend -- nc -zv postgres-service 5432`
3. Verify DATABASE_URL: `kubectl get configmap todo-backend-config -n todo-app -o yaml`

### If Can't Access via Browser

1. Verify Ingress: `kubectl get ingress -n todo-app`
2. Check Ingress controller: `kubectl get pods -n ingress-nginx`
3. Verify hosts file: `ping todo.local`
4. Check Minikube IP: `minikube ip`

---

## ✅ Completion Checklist

Once all checks pass:

- [ ] Application accessible at http://todo.local
- [ ] All pods running (no restarts)
- [ ] No errors in logs
- [ ] Health checks passing
- [ ] Database connection working
- [ ] API endpoints responding
- [ ] Frontend loading correctly
- [ ] Authentication configured
- [ ] AI chatbot configured
- [ ] Documentation reviewed

---

## 📝 Summary Report Template

```
Deployment Verification Report
Date: _______________
Cluster: Minikube
Namespace: todo-app

✅ Pre-Deployment Checks: PASSED / FAILED
✅ Deployment: PASSED / FAILED
✅ Post-Deployment: PASSED / FAILED
✅ Feature Testing: PASSED / FAILED

Issues Found:
-

Recommendations:
-

Next Steps:
-
```

---

**Quick Status Check Command:**
```bash
echo "=== Namespace ===" && \
kubectl get namespace todo-app && \
echo -e "\n=== Secrets ===" && \
kubectl get secret -n todo-app && \
echo -e "\n=== ConfigMaps ===" && \
kubectl get configmap -n todo-app && \
echo -e "\n=== Deployments ===" && \
kubectl get deployments -n todo-app && \
echo -e "\n=== Pods ===" && \
kubectl get pods -n todo-app && \
echo -e "\n=== Services ===" && \
kubectl get svc -n todo-app && \
echo -e "\n=== Ingress ===" && \
kubectl get ingress -n todo-app
```

Save this output for reference!
