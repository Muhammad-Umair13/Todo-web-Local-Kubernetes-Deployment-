# Todo Application Helm Charts

Complete Kubernetes deployment configuration for the Todo application (FastAPI backend + Next.js frontend).

## 📁 Repository Structure

```
charts/
├── todo-backend/              # Backend Helm Chart
│   ├── Chart.yaml            # Chart metadata
│   ├── values.yaml           # Configuration values
│   └── templates/
│       ├── _helpers.tpl      # Template helpers
│       ├── configmap.yaml    # Environment variables (non-sensitive)
│       ├── deployment.yaml   # Backend deployment
│       └── service.yaml      # Backend service
│
├── todo-frontend/            # Frontend Helm Chart
│   ├── Chart.yaml            # Chart metadata
│   ├── values.yaml           # Configuration values
│   └── templates/
│       ├── _helpers.tpl      # Template helpers
│       ├── configmap.yaml    # Environment variables
│       ├── deployment.yaml   # Frontend deployment
│       ├── service.yaml      # Frontend service
│       └── ingress.yaml      # Ingress configuration
│
├── todo-secrets-template.yaml # Secret template (DO NOT commit actual secrets!)
├── deploy.sh                 # Bash deployment script
├── deploy.bat                # Windows deployment script
├── QUICK_START.md            # 5-minute deployment guide
├── DEPLOYMENT_GUIDE.md       # Comprehensive deployment documentation
├── CHANGES_SUMMARY.md        # Summary of configuration changes
└── README.md                 # This file
```

## 🚀 Quick Start

### For the Impatient (5 minutes)

```bash
# 1. Create secrets (REPLACE with your actual values!)
kubectl create namespace todo-app
kubectl create secret generic todo-secrets \
  --from-literal=JWT_SECRET="$(openssl rand -base64 32)" \
  --from-literal=GEMINI_API_KEY='YOUR-GEMINI-API-KEY' \
  --namespace=todo-app

# 2. Deploy PostgreSQL
helm repo add bitnami https://charts.bitnami.com/bitnami
helm install postgres bitnami/postgresql \
  --namespace todo-app \
  --set auth.username=postgres \
  --set auth.password=postgres \
  --set auth.database=todo_db \
  --set primary.service.name=postgres-service

# 3. Build images (Minikube)
eval $(minikube docker-env)
docker build -t todo-backend:latest ../backend
docker build -t todo-frontend:latest ../frontend

# 4. Deploy
helm install todo-backend ./todo-backend --namespace todo-app
helm install todo-frontend ./todo-frontend --namespace todo-app

# 5. Access at http://todo.local (after setting up hosts file)
```

See [QUICK_START.md](./QUICK_START.md) for detailed steps.

### Using Automated Scripts

**Linux/Mac:**
```bash
chmod +x deploy.sh
./deploy.sh setup
./deploy.sh build
./deploy.sh deploy
```

**Windows:**
```batch
deploy.bat setup
deploy.bat build
deploy.bat deploy
```

## 📋 What's Included

### Backend Chart (`todo-backend`)

**Kubernetes Resources:**
- Deployment with health probes (liveness + readiness)
- ClusterIP Service (port 8000)
- ConfigMap with environment variables
- Secret reference for sensitive data

**Configuration (values.yaml):**
```yaml
image:
  repository: todo-backend
  tag: latest
  pullPolicy: Never  # For Minikube

service:
  type: ClusterIP
  port: 8000

config:
  databaseUrl: postgresql://postgres:postgres@postgres-service.todo-app.svc.cluster.local:5432/todo_db
  appName: todo-api
  environment: production
  logLevel: INFO
  corsOrigins: http://todo.local,http://localhost:3000
  jwtAlgorithm: HS256
  jwtAudience: todo-api
  jwtIssuer: better-auth
  geminiModel: gemini-2.0-flash

resources:
  limits:
    cpu: 500m
    memory: 512Mi
  requests:
    cpu: 100m
    memory: 128Mi
```

**Environment Variables Provided:**
- `DATABASE_URL` - PostgreSQL connection string
- `APP_NAME` - Application name for logging
- `ENVIRONMENT` - Environment mode (production/development)
- `LOG_LEVEL` - Logging level (INFO, DEBUG, etc.)
- `CORS_ORIGINS` - Allowed CORS origins
- `JWT_ALGORITHM` - JWT signing algorithm
- `JWT_AUDIENCE` - JWT audience claim
- `JWT_ISSUER` - JWT issuer claim
- `JWT_SECRET` - From Secret (sensitive)
- `GEMINI_API_KEY` - From Secret (sensitive)
- `GEMINI_MODEL` - AI model name

### Frontend Chart (`todo-frontend`)

**Kubernetes Resources:**
- Deployment with health probes
- ClusterIP Service (port 3000)
- ConfigMap with API URL
- Ingress for external access

**Configuration (values.yaml):**
```yaml
image:
  repository: todo-frontend
  tag: latest
  pullPolicy: Never  # For Minikube

service:
  type: ClusterIP
  port: 3000

ingress:
  enabled: true
  className: nginx
  hosts:
    - host: todo.local
      paths:
        - path: /api
          pathType: Prefix
          serviceName: todo-backend
          servicePort: 8000
        - path: /
          pathType: Prefix
          serviceName: todo-frontend
          servicePort: 3000

configMap:
  NEXT_PUBLIC_API_URL: http://todo-backend.todo-app.svc.cluster.local:8000

resources:
  limits:
    cpu: 500m
    memory: 512Mi
  requests:
    cpu: 100m
    memory: 128Mi
```

**Environment Variables Provided:**
- `NEXT_PUBLIC_API_URL` - Backend API URL (using Kubernetes DNS)

## 🔐 Secrets Management

### Required Secrets

Your application requires these secrets:

| Secret | Required | How to Generate | Purpose |
|--------|----------|----------------|---------|
| `JWT_SECRET` | Yes | `openssl rand -base64 32` | JWT token signing |
| `GEMINI_API_KEY` | Yes | https://makersuite.google.com/app/apikey | AI chatbot functionality |

### Creating Secrets

**Method 1: kubectl (Quick)**
```bash
kubectl create secret generic todo-secrets \
  --from-literal=JWT_SECRET='your-jwt-secret-32-chars-minimum' \
  --from-literal=GEMINI_API_KEY='your-gemini-api-key' \
  --namespace=todo-app
```

**Method 2: From file**
```bash
# Create .secrets.env file
JWT_SECRET=your-jwt-secret-32-chars-minimum
GEMINI_API_KEY=your-gemini-api-key

# Create secret
kubectl create secret generic todo-secrets \
  --from-env-file=.secrets.env \
  --namespace=todo-app

# IMPORTANT: Add .secrets.env to .gitignore!
```

**Method 3: Using template**
See [todo-secrets-template.yaml](./todo-secrets-template.yaml) for detailed instructions.

⚠️ **CRITICAL:** Never commit actual secrets to Git!

## 🗄️ Database Setup

### Option 1: PostgreSQL in Kubernetes (Development)

```bash
helm repo add bitnami https://charts.bitnami.com/bitnami
helm install postgres bitnami/postgresql \
  --namespace todo-app \
  --set auth.username=postgres \
  --set auth.password=postgres \
  --set auth.database=todo_db \
  --set primary.service.name=postgres-service
```

### Option 2: External Database (Production)

Update `todo-backend/values.yaml`:
```yaml
config:
  databaseUrl: "postgresql://user:pass@external-db-host:5432/todo_db?sslmode=require"
```

## 🌐 Networking

### Service-to-Service Communication

The frontend communicates with the backend using Kubernetes internal DNS:
```
http://todo-backend.todo-app.svc.cluster.local:8000
```

### External Access

Ingress routes external traffic:
- `http://todo.local/` → Frontend (port 3000)
- `http://todo.local/api` → Backend (port 8000)

**Setup hosts file:**
```bash
# Get Minikube IP
minikube ip

# Add to /etc/hosts (Linux/Mac) or C:\Windows\System32\drivers\etc\hosts (Windows)
192.168.49.2 todo.local
```

## 📊 Architecture Diagram

```
┌─────────────────────────────────────────────────────────────┐
│                      User Browser                            │
└──────────────────────────┬──────────────────────────────────┘
                           │ http://todo.local
                           ▼
┌─────────────────────────────────────────────────────────────┐
│                   Ingress Controller                          │
│  - Routes / to frontend                                       │
│  - Routes /api to backend                                     │
└───────────────┬──────────────────────┬──────────────────────┘
                │                       │
                ▼                       ▼
┌───────────────────────┐   ┌────────────────────────┐
│  Frontend Service     │   │  Backend Service       │
│  ClusterIP:3000       │   │  ClusterIP:8000        │
└───────────┬───────────┘   └────────┬───────────────┘
            │                        │
            ▼                        ▼
┌───────────────────────┐   ┌────────────────────────┐
│  Frontend Pod         │   │  Backend Pod           │
│  Next.js 14           │   │  FastAPI + Python      │
│  todo-frontend:latest │   │  todo-backend:latest   │
│                       │   │                        │
│  ConfigMap:           │   │  ConfigMap:            │
│  - API_URL            │   │  - DATABASE_URL        │
│                       │   │  - APP_NAME            │
│                       │   │  - ENVIRONMENT         │
│                       │   │  - LOG_LEVEL           │
│                       │   │  - CORS_ORIGINS        │
│                       │   │  - JWT_* (config)      │
│                       │   │  - GEMINI_MODEL        │
│                       │   │                        │
│                       │   │  Secret:               │
│                       │   │  - JWT_SECRET          │
│                       │   │  - GEMINI_API_KEY      │
└───────────────────────┘   └────────┬───────────────┘
                                     │
                                     │ tcp:5432
                                     ▼
                            ┌────────────────────────┐
                            │  PostgreSQL Service    │
                            │  postgres-service:5432 │
                            └────────┬───────────────┘
                                     │
                                     ▼
                            ┌────────────────────────┐
                            │  PostgreSQL Pod        │
                            │  Database: todo_db     │
                            └────────────────────────┘
```

## 🔍 Verification & Debugging

### Check Deployment Status
```bash
# All resources
kubectl get all -n todo-app

# Specific resources
kubectl get pods -n todo-app
kubectl get svc -n todo-app
kubectl get ingress -n todo-app
kubectl get configmap -n todo-app
kubectl get secret -n todo-app
```

### View Logs
```bash
# Backend logs
kubectl logs -n todo-app -l app.kubernetes.io/name=todo-backend --tail=100 -f

# Frontend logs
kubectl logs -n todo-app -l app.kubernetes.io/name=todo-frontend --tail=100 -f

# PostgreSQL logs
kubectl logs -n todo-app -l app.kubernetes.io/name=postgresql --tail=100 -f
```

### Test Connectivity
```bash
# Test backend health
kubectl exec -n todo-app deployment/todo-backend -- curl -f http://localhost:8000/health

# Test database connection from backend
kubectl exec -n todo-app deployment/todo-backend -- nc -zv postgres-service 5432

# Test frontend to backend connectivity
kubectl exec -n todo-app deployment/todo-frontend -- curl -f http://todo-backend:8000/health
```

### Check Environment Variables
```bash
# Backend environment
kubectl exec -n todo-app deployment/todo-backend -- env | sort

# Frontend environment
kubectl exec -n todo-app deployment/todo-frontend -- env | sort
```

### Common Issues

See [DEPLOYMENT_GUIDE.md](./DEPLOYMENT_GUIDE.md) troubleshooting section for detailed solutions.

## 🔄 Update & Maintenance

### Update Configuration
```bash
# Edit values.yaml
nano todo-backend/values.yaml

# Apply changes
helm upgrade todo-backend ./todo-backend --namespace todo-app
```

### Update Images
```bash
# Rebuild (in Minikube Docker env)
eval $(minikube docker-env)
docker build -t todo-backend:latest ../backend
docker build -t todo-frontend:latest ../frontend

# Restart deployments
kubectl rollout restart deployment/todo-backend -n todo-app
kubectl rollout restart deployment/todo-frontend -n todo-app
```

### Update Secrets
```bash
# Delete existing
kubectl delete secret todo-secrets -n todo-app

# Recreate
kubectl create secret generic todo-secrets \
  --from-literal=JWT_SECRET='new-value' \
  --from-literal=GEMINI_API_KEY='new-value' \
  --namespace=todo-app

# Restart to pick up changes
kubectl rollout restart deployment/todo-backend -n todo-app
```

## 📚 Documentation

| Document | Description |
|----------|-------------|
| [QUICK_START.md](./QUICK_START.md) | 5-minute deployment guide |
| [DEPLOYMENT_GUIDE.md](./DEPLOYMENT_GUIDE.md) | Comprehensive deployment documentation |
| [CHANGES_SUMMARY.md](./CHANGES_SUMMARY.md) | Summary of configuration changes made |
| [todo-secrets-template.yaml](./todo-secrets-template.yaml) | Template for creating secrets |
| [deploy.sh](./deploy.sh) | Automated deployment script (Bash) |
| [deploy.bat](./deploy.bat) | Automated deployment script (Windows) |

## 🎯 Configuration Summary

### What Was Changed

✅ **Backend ConfigMap** - Added all required environment variables from `backend/src/core/config.py`:
- Added `APP_NAME`, `ENVIRONMENT`, `LOG_LEVEL`
- Added JWT configuration (`JWT_ALGORITHM`, `JWT_AUDIENCE`, `JWT_ISSUER`)
- Added Gemini model configuration
- Changed database from SQLite to PostgreSQL

✅ **Secrets Template** - Created template for required secrets:
- `JWT_SECRET` (minimum 32 characters)
- `GEMINI_API_KEY` (from Google Gemini)

✅ **Database Configuration** - Updated to PostgreSQL:
- Connection string uses Kubernetes DNS
- Points to `postgres-service` in same namespace

✅ **Documentation** - Created comprehensive guides:
- Quick start guide for fast deployment
- Detailed deployment guide with troubleshooting
- Automated deployment scripts for Windows and Linux

### Required Actions

Before deploying, you must:
1. ✅ Create secrets with actual values (never use template defaults!)
2. ✅ Deploy PostgreSQL or configure external database
3. ✅ Build Docker images in Minikube's Docker daemon (for local deployment)
4. ✅ Configure hosts file for `todo.local`
5. ✅ Review and customize `values.yaml` for your environment

## 🚀 Production Deployment

### Checklist

- [ ] Use external managed database (AWS RDS, Google Cloud SQL, etc.)
- [ ] Implement proper secrets management (Sealed Secrets, External Secrets Operator)
- [ ] Configure TLS/HTTPS with cert-manager and Let's Encrypt
- [ ] Set up monitoring (Prometheus, Grafana)
- [ ] Configure centralized logging (ELK, Loki)
- [ ] Implement database backups
- [ ] Configure Horizontal Pod Autoscaler (HPA)
- [ ] Tune resource limits based on load testing
- [ ] Set up CI/CD pipeline (GitHub Actions, GitLab CI)
- [ ] Implement GitOps (ArgoCD, Flux)
- [ ] Configure network policies for security
- [ ] Set up alerting and on-call rotation
- [ ] Document runbooks for common operations

### Production Values Example

Create `values-prod.yaml`:
```yaml
replicaCount: 3

image:
  repository: your-registry.io/todo-backend
  tag: v1.0.0
  pullPolicy: IfNotPresent

resources:
  limits:
    cpu: 1000m
    memory: 1Gi
  requests:
    cpu: 250m
    memory: 256Mi

config:
  databaseUrl: "postgresql://user:pass@prod-db.example.com:5432/todo_db?sslmode=require"
  environment: "production"
  logLevel: "INFO"
  corsOrigins: "https://todo.example.com"
```

Deploy with production values:
```bash
helm install todo-backend ./todo-backend \
  --namespace todo-app-prod \
  --values values-prod.yaml
```

## 📞 Support

For issues or questions:
1. Check the [DEPLOYMENT_GUIDE.md](./DEPLOYMENT_GUIDE.md) troubleshooting section
2. Review pod logs: `kubectl logs -n todo-app <pod-name>`
3. Check events: `kubectl get events -n todo-app --sort-by='.lastTimestamp'`
4. Describe resources: `kubectl describe <resource> <name> -n todo-app`

## 📝 License

This Helm chart configuration is part of the Todo Application project.

## 🤝 Contributing

When making changes to charts:
1. Test locally with Minikube
2. Update documentation
3. Increment chart version in `Chart.yaml`
4. Test upgrade path from previous version
5. Document breaking changes

---

**Quick Links:**
- 🚀 [Quick Start](./QUICK_START.md) - Get started in 5 minutes
- 📖 [Full Guide](./DEPLOYMENT_GUIDE.md) - Comprehensive deployment documentation
- 📋 [Changes](./CHANGES_SUMMARY.md) - What was modified and why
- 🔐 [Secrets](./todo-secrets-template.yaml) - Secret template

**Happy Deploying! 🎉**
