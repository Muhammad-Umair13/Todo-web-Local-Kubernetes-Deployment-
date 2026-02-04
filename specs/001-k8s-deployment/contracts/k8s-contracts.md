# Kubernetes Resource Contracts: Phase IV

**Feature**: 001-k8s-deployment
**Date**: 2026-02-03

## Namespace Contract

### Specification
```yaml
apiVersion: v1
kind: Namespace
metadata:
  name: todo-app
  labels:
    app: todo
    phase: iv
```

### Creation Command
```bash
kubectl create namespace todo-app
```

### Verification
```bash
kubectl get namespace todo-app
# Expected: NAME       STATUS   AGE
#          todo-app   Active   Xs
```

---

## Secret Contract

### Specification
```yaml
apiVersion: v1
kind: Secret
metadata:
  name: todo-secrets
  namespace: todo-app
type: Opaque
data:
  DATABASE_URL: <base64-encoded>
  OPENAI_API_KEY: <base64-encoded>
  BETTER_AUTH_SECRET: <base64-encoded>
```

### Creation Command
```bash
kubectl create secret generic todo-secrets \
  --namespace todo-app \
  --from-literal=DATABASE_URL="postgresql://user:pass@host/db?sslmode=require" \
  --from-literal=OPENAI_API_KEY="sk-..." \
  --from-literal=BETTER_AUTH_SECRET="your-secret-here"
```

### Verification
```bash
kubectl get secret todo-secrets -n todo-app
# Expected: NAME           TYPE     DATA   AGE
#          todo-secrets   Opaque   3      Xs

# Verify keys exist (values remain hidden)
kubectl describe secret todo-secrets -n todo-app
# Expected: Data section shows DATABASE_URL, OPENAI_API_KEY, BETTER_AUTH_SECRET
```

### Security Notes
- NEVER commit actual secret values to version control
- NEVER run `kubectl get secret -o yaml` in shared environments
- Rotate secrets by deleting and recreating

---

## Helm Install Contracts

### Backend Installation
```bash
helm install todo-backend ./charts/todo-backend/ \
  --namespace todo-app \
  --wait \
  --timeout 2m
```

### Frontend Installation
```bash
helm install todo-frontend ./charts/todo-frontend/ \
  --namespace todo-app \
  --wait \
  --timeout 2m
```

### Installation Verification
```bash
helm list -n todo-app
# Expected:
# NAME            NAMESPACE  REVISION  STATUS    CHART                APP VERSION
# todo-backend    todo-app   1         deployed  todo-backend-0.1.0   1.0.0
# todo-frontend   todo-app   1         deployed  todo-frontend-0.1.0  1.0.0
```

---

## Pod Status Contracts

### Expected Pod State
```bash
kubectl get pods -n todo-app
# Expected:
# NAME                             READY   STATUS    RESTARTS   AGE
# todo-backend-xxxxxxxxxx-xxxxx    1/1     Running   0          Xm
# todo-frontend-xxxxxxxxxx-xxxxx   1/1     Running   0          Xm
```

### Pod Readiness Criteria
- STATUS: `Running`
- READY: `1/1`
- RESTARTS: `0` (initial deployment)

### Troubleshooting Commands
```bash
# Check pod events
kubectl describe pod -l app.kubernetes.io/name=todo-backend -n todo-app

# Check container logs
kubectl logs -l app.kubernetes.io/name=todo-backend -n todo-app

# Check for CrashLoopBackOff
kubectl get pods -n todo-app --watch
```

---

## Service Contracts

### Backend Service
```yaml
apiVersion: v1
kind: Service
metadata:
  name: todo-backend
  namespace: todo-app
spec:
  type: ClusterIP
  ports:
    - port: 8000
      targetPort: 8000
  selector:
    app.kubernetes.io/name: todo-backend
```

### Frontend Service
```yaml
apiVersion: v1
kind: Service
metadata:
  name: todo-frontend
  namespace: todo-app
spec:
  type: ClusterIP
  ports:
    - port: 3000
      targetPort: 3000
  selector:
    app.kubernetes.io/name: todo-frontend
```

### Verification
```bash
kubectl get svc -n todo-app
# Expected:
# NAME            TYPE        CLUSTER-IP      EXTERNAL-IP   PORT(S)    AGE
# todo-backend    ClusterIP   10.x.x.x        <none>        8000/TCP   Xm
# todo-frontend   ClusterIP   10.x.x.x        <none>        3000/TCP   Xm
```

---

## Ingress Contract

### Specification
```yaml
apiVersion: networking.k8s.io/v1
kind: Ingress
metadata:
  name: todo-frontend
  namespace: todo-app
  annotations:
    nginx.ingress.kubernetes.io/rewrite-target: /$2
spec:
  ingressClassName: nginx
  rules:
    - http:
        paths:
          - path: /api(/|$)(.*)
            pathType: ImplementationSpecific
            backend:
              service:
                name: todo-backend
                port:
                  number: 8000
          - path: /(.*)
            pathType: ImplementationSpecific
            backend:
              service:
                name: todo-frontend
                port:
                  number: 3000
```

### Verification
```bash
kubectl get ingress -n todo-app
# Expected:
# NAME            CLASS   HOSTS   ADDRESS        PORTS   AGE
# todo-frontend   nginx   *       192.168.x.x    80      Xm
```

### Address Assignment
- ADDRESS field MUST show an IP (not empty)
- If empty after 1 minute, check ingress addon: `minikube addons enable ingress`

---

## End-to-End Access Contracts

### Get Minikube IP
```bash
minikube ip
# Returns: 192.168.x.x (or similar)
```

### Frontend Access
```bash
curl http://$(minikube ip)/
# Expected: HTML content with Next.js application
```

### Backend API Docs Access
```bash
curl http://$(minikube ip)/api/docs
# Expected: Swagger UI HTML
```

### Full URL Format
- Frontend: `http://<minikube-ip>/`
- Backend API: `http://<minikube-ip>/api/`
- Backend Docs: `http://<minikube-ip>/api/docs`

---

## Resource Cleanup Contracts

### Uninstall Helm Releases
```bash
helm uninstall todo-frontend -n todo-app
helm uninstall todo-backend -n todo-app
```

### Delete Secret
```bash
kubectl delete secret todo-secrets -n todo-app
```

### Delete Namespace (removes everything)
```bash
kubectl delete namespace todo-app
```

### Full Cleanup Sequence
```bash
# Order matters: releases first, then secret, then namespace
helm uninstall todo-frontend -n todo-app
helm uninstall todo-backend -n todo-app
kubectl delete secret todo-secrets -n todo-app
kubectl delete namespace todo-app
```

---

## Health Check Contracts

### Backend Health
```bash
# From within cluster (via kubectl exec)
kubectl run curl-test --image=curlimages/curl -i --rm --restart=Never -n todo-app -- \
  curl -s http://todo-backend:8000/docs | head -5

# Expected: Swagger UI HTML
```

### Frontend Health
```bash
kubectl run curl-test --image=curlimages/curl -i --rm --restart=Never -n todo-app -- \
  curl -s http://todo-frontend:3000 | head -5

# Expected: Next.js HTML
```

### Inter-Service Communication
```bash
# Verify frontend can reach backend via cluster DNS
kubectl run curl-test --image=curlimages/curl -i --rm --restart=Never -n todo-app -- \
  curl -s http://todo-backend.todo-app.svc.cluster.local:8000/docs | head -5

# Expected: Swagger UI HTML (proves DNS resolution works)
```
