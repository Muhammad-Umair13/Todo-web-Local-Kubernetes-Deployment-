# Todo Application Kubernetes Architecture

## 🏗️ High-Level Architecture

```
┌─────────────────────────────────────────────────────────────────┐
│                         Internet / User                          │
└────────────────────────────┬────────────────────────────────────┘
                             │
                             │ http://todo.local
                             │
┌────────────────────────────▼────────────────────────────────────┐
│                     Kubernetes Cluster                           │
│  ┌───────────────────────────────────────────────────────────┐  │
│  │                  Ingress Controller (nginx)                │  │
│  │  - Routes / → Frontend Service                             │  │
│  │  - Routes /api → Backend Service                           │  │
│  └───────────────────┬──────────────────┬────────────────────┘  │
│                      │                   │                       │
│         ┌────────────▼────────┐  ┌──────▼──────────┐           │
│         │  Frontend Service   │  │ Backend Service │           │
│         │  (ClusterIP:3000)   │  │ (ClusterIP:8000)│           │
│         └────────────┬────────┘  └──────┬──────────┘           │
│                      │                   │                       │
│         ┌────────────▼────────┐  ┌──────▼──────────┐           │
│         │   Frontend Pod(s)   │  │  Backend Pod(s) │           │
│         │  ┌──────────────┐   │  │  ┌──────────┐  │           │
│         │  │ Next.js 14   │   │  │  │  FastAPI │  │           │
│         │  │ TypeScript   │   │  │  │  Python  │  │           │
│         │  │ Tailwind CSS │   │  │  │  Pydantic│  │           │
│         │  └──────────────┘   │  │  └────┬─────┘  │           │
│         │                      │  │       │        │           │
│         │  ConfigMap:          │  │       │ PostgreSQL         │
│         │  - API_URL ────────────────────►│ connection         │
│         │                      │  │       │        │           │
│         └──────────────────────┘  │  ConfigMap:   │           │
│                                    │  - DB_URL     │           │
│                                    │  - APP_NAME   │           │
│                                    │  - JWT_*      │           │
│                                    │  - GEMINI_*   │           │
│                                    │               │           │
│                                    │  Secret:      │           │
│                                    │  - JWT_SECRET │           │
│                                    │  - GEMINI_KEY │           │
│                                    └───────┬───────┘           │
│                                            │                    │
│                               ┌────────────▼────────────┐      │
│                               │   PostgreSQL Service    │      │
│                               │   (ClusterIP:5432)      │      │
│                               └────────────┬────────────┘      │
│                                            │                    │
│                               ┌────────────▼────────────┐      │
│                               │    PostgreSQL Pod       │      │
│                               │  ┌──────────────────┐   │      │
│                               │  │  PostgreSQL DB   │   │      │
│                               │  │  Database: todo  │   │      │
│                               │  └──────────────────┘   │      │
│                               └─────────────────────────┘      │
│                                                                 │
└─────────────────────────────────────────────────────────────────┘
```

## 🔄 Request Flow

### Frontend Page Load
```
User Browser
    │
    │ 1. HTTP GET http://todo.local/
    │
    ▼
Ingress Controller
    │
    │ 2. Route to Frontend Service
    │
    ▼
Frontend Service (ClusterIP)
    │
    │ 3. Forward to Frontend Pod
    │
    ▼
Frontend Pod (Next.js)
    │
    │ 4. Render React components
    │ 5. Read NEXT_PUBLIC_API_URL from ConfigMap
    │
    └──► Returns HTML + JavaScript
         │
         └──► User Browser (App loaded)
```

### API Request Flow
```
User Browser (Frontend App)
    │
    │ 1. Fetch data from API
    │    (e.g., GET /api/todos)
    │
    ▼
Ingress Controller
    │
    │ 2. Match /api/* path
    │    Route to Backend Service
    │
    ▼
Backend Service (ClusterIP)
    │
    │ 3. Forward to Backend Pod
    │
    ▼
Backend Pod (FastAPI)
    │
    │ 4. Authenticate request (JWT)
    │ 5. Read config from ConfigMap
    │ 6. Read secrets from Secret
    │
    ▼
PostgreSQL Service
    │
    │ 7. Query database
    │
    ▼
PostgreSQL Pod
    │
    │ 8. Execute SQL query
    │ 9. Return results
    │
    └──► Back to Backend
         │
         └──► Response to User Browser
```

### AI Chatbot Request Flow
```
User Browser
    │
    │ 1. Send chat message
    │    POST /api/chatbot/chat
    │
    ▼
Ingress → Backend Service → Backend Pod
                                │
                                │ 2. Load GEMINI_API_KEY from Secret
                                │ 3. Load GEMINI_MODEL from ConfigMap
                                │
                                ▼
                         Google Gemini API
                                │
                                │ 4. Process message
                                │ 5. Generate response
                                │
                                └──► Back to Backend
                                     │
                                     └──► Response to User
```

## 🗂️ Data Flow

### Configuration Data Flow
```
values.yaml
    │
    │ Helm Template Processing
    │
    ▼
ConfigMap YAML
    │
    │ kubectl apply
    │
    ▼
ConfigMap in Kubernetes
    │
    │ envFrom: configMapRef
    │
    ▼
Pod Environment Variables
    │
    │ Application reads env vars
    │
    ▼
Backend/Frontend Code
```

### Secret Data Flow
```
Secret Creation (kubectl or template)
    │
    │ Base64 encoded values
    │
    ▼
Secret in Kubernetes (encrypted at rest)
    │
    │ envFrom: secretRef
    │
    ▼
Pod Environment Variables (decrypted)
    │
    │ Application reads env vars
    │
    ▼
Backend Code (JWT, Gemini API)
```

## 📦 Component Details

### Frontend Pod

**Image:** `todo-frontend:latest`

**Environment Variables:**
- `NEXT_PUBLIC_API_URL` - Backend API endpoint

**Exposed Ports:**
- `3000` - HTTP server

**Health Checks:**
- Liveness: GET `/` every 10s (delay 10s)
- Readiness: GET `/` every 5s (delay 5s)

**Resources:**
- Requests: 100m CPU, 128Mi Memory
- Limits: 500m CPU, 512Mi Memory

**Dependencies:**
- Backend Service (for API calls)

### Backend Pod

**Image:** `todo-backend:latest`

**Environment Variables (ConfigMap):**
- `DATABASE_URL` - PostgreSQL connection string
- `APP_NAME` - Application identifier
- `ENVIRONMENT` - Deployment environment
- `LOG_LEVEL` - Logging verbosity
- `CORS_ORIGINS` - Allowed CORS origins
- `JWT_ALGORITHM` - JWT signing algorithm
- `JWT_AUDIENCE` - JWT audience claim
- `JWT_ISSUER` - JWT issuer claim
- `GEMINI_MODEL` - AI model name

**Environment Variables (Secret):**
- `JWT_SECRET` - JWT signing secret
- `GEMINI_API_KEY` - Google Gemini API key

**Exposed Ports:**
- `8000` - HTTP API server

**Health Checks:**
- Liveness: GET `/health` every 20s (delay 15s)
- Readiness: GET `/health` every 10s (delay 5s)

**Resources:**
- Requests: 100m CPU, 128Mi Memory
- Limits: 500m CPU, 512Mi Memory

**Dependencies:**
- PostgreSQL Service (database)
- todo-secrets Secret (authentication)
- Google Gemini API (external, AI features)

### PostgreSQL Pod

**Image:** `bitnami/postgresql:latest`

**Exposed Ports:**
- `5432` - PostgreSQL server

**Persistent Storage:**
- Volume for database data (optional, configure for production)

**Configuration:**
- Database: `todo_db`
- Username: `postgres`
- Password: Configured via Helm values

## 🔐 Security Architecture

### Network Policies (Optional - to be implemented)
```
┌─────────────────────────────────────────┐
│  Default: Deny All Ingress/Egress      │
└─────────────────────────────────────────┘
                 │
    ┌────────────┼────────────┐
    │            │            │
    ▼            ▼            ▼
┌──────────┐ ┌──────────┐ ┌──────────┐
│ Frontend │ │ Backend  │ │PostgreSQL│
│          │ │          │ │          │
│ Allow:   │ │ Allow:   │ │ Allow:   │
│ - Ingress│ │ - Ingress│ │ - From   │
│   from   │ │   from   │ │   Backend│
│   Ingress│ │   Ingress│ │   only   │
│ - Egress │ │   and    │ │          │
│   to     │ │   Frontend│          │
│   Backend│ │ - Egress │ │          │
│          │ │   to     │ │          │
│          │ │   DB &   │ │          │
│          │ │   Gemini │ │          │
└──────────┘ └──────────┘ └──────────┘
```

### Secrets Management
```
Developer Machine
    │
    │ 1. Generate secrets
    │    (openssl, API portals)
    │
    ▼
kubectl create secret
    │
    │ 2. Store in etcd (encrypted)
    │
    ▼
Kubernetes Secret
    │
    │ 3. Mount to Pod
    │    (memory only, not disk)
    │
    ▼
Backend Pod Environment
    │
    │ 4. Application access
    │    (in-memory only)
    │
    └──► Never logged or exposed
```

### Authentication Flow
```
User Login
    │
    │ 1. POST /api/auth/login
    │    { email, password }
    │
    ▼
Backend receives request
    │
    │ 2. Query database for user
    │
    ▼
Password verification
    │
    │ 3. Verify using JWT_SECRET
    │
    ▼
Generate JWT token
    │
    │ 4. Sign with JWT_SECRET
    │    Include: audience, issuer
    │
    ▼
Return token to user
    │
    │ 5. Store in browser
    │    (httpOnly cookie)
    │
    └──► User authenticated

Subsequent Requests:
    │
    │ Include JWT in Authorization header
    │
    ▼
Backend validates JWT
    │
    │ Verify: signature, audience, issuer
    │ Using: JWT_SECRET from Secret
    │
    └──► Request processed if valid
```

## 📊 Scaling Strategy

### Horizontal Scaling
```
Load Increase
    │
    │ Metrics: CPU > 70%
    │
    ▼
HPA (Horizontal Pod Autoscaler)
    │
    │ Decision: Scale up
    │
    ▼
New Pods Created
    │
    ├──► Frontend Pod 2
    ├──► Frontend Pod 3
    ├──► Backend Pod 2
    └──► Backend Pod 3
         │
         │ All pods behind same Service
         │
         ▼
Load Balancer (Service)
    │
    └──► Distributes traffic
```

### Vertical Scaling
```yaml
# Adjust resources in values.yaml
resources:
  limits:
    cpu: 1000m      # Increase CPU
    memory: 1Gi     # Increase memory
  requests:
    cpu: 250m
    memory: 256Mi
```

## 🔄 Deployment Strategy

### Rolling Update (Default)
```
Current State: v1.0
    │
    │ 1. Deploy v1.1
    │
    ▼
Create new Pod (v1.1)
    │
    │ 2. Wait for readiness probe
    │
    ▼
New Pod ready
    │
    │ 3. Add to Service endpoints
    │
    ▼
Terminate old Pod (v1.0)
    │
    │ 4. Drain connections
    │
    └──► Old Pod removed

At any time:
- Mix of v1.0 and v1.1 pods
- Zero downtime
- Gradual rollout
```

### Blue/Green Deployment (Advanced)
```
Production (Blue)
    │
    │ All traffic
    │
    ▼
Deploy Green (new version)
    │
    │ No traffic initially
    │
    ▼
Test Green environment
    │
    │ Smoke tests pass
    │
    ▼
Switch Service selector
    │
    │ From: version=blue
    │ To:   version=green
    │
    ▼
All traffic to Green
    │
    └──► Keep Blue for rollback
```

## 🔍 Observability

### Logging Flow
```
Application Logs
    │
    │ stdout/stderr
    │
    ▼
Container Runtime
    │
    │ JSON format
    │
    ▼
Log Aggregator (optional)
    │
    ├──► Elasticsearch (storage)
    ├──► Loki (storage)
    └──► CloudWatch (cloud)
         │
         ▼
    Visualization
    (Kibana, Grafana)
```

### Metrics Flow
```
Application Metrics
    │
    │ /metrics endpoint
    │
    ▼
Prometheus Scraper
    │
    │ Pull every 15s
    │
    ▼
Prometheus Storage
    │
    │ Time-series DB
    │
    ▼
Grafana Dashboards
    │
    └──► Visual monitoring
```

### Health Check Flow
```
Kubernetes Scheduler
    │
    │ Every N seconds
    │
    ├──► Liveness Probe
    │    (Is pod alive?)
    │    └──► Restart if fails
    │
    └──► Readiness Probe
         (Can handle traffic?)
         └──► Remove from Service if fails
```

## 🚀 Deployment Workflow

### Development to Production
```
1. Code Changes
   ├──► Git commit
   └──► Git push

2. CI Pipeline (GitHub Actions)
   ├──► Run tests
   ├──► Build Docker images
   ├──► Tag with version
   └──► Push to registry

3. CD Pipeline
   ├──► Update Helm values
   │    (new image tag)
   ├──► Helm upgrade
   └──► Verify deployment

4. Monitoring
   ├──► Check health
   ├──► Review metrics
   └──► Check logs

5. Success or Rollback
   └──► If issues: helm rollback
```

## 🗺️ DNS Resolution

### Internal (Cluster DNS)
```
Pod needs to call backend service:

1. Application code:
   fetch('http://todo-backend.todo-app.svc.cluster.local:8000/api/health')

2. DNS query:
   Pod → CoreDNS → Resolves to Service ClusterIP

3. Service forwards to Pod:
   Service → Random healthy Pod (load balanced)

Formats:
- Full:  service-name.namespace.svc.cluster.local
- Short: service-name.namespace
- Same namespace: service-name
```

### External (Ingress)
```
User types: http://todo.local

1. Browser → Local DNS (hosts file)
   todo.local → 192.168.49.2 (Minikube IP)

2. HTTP request → Minikube IP:80

3. Ingress Controller receives request:
   - Inspects Host header: todo.local
   - Inspects Path: / or /api

4. Routes to appropriate Service:
   - / → Frontend Service
   - /api → Backend Service

5. Service forwards to Pod
```

## 📁 File System Layout

### Backend Pod
```
/
├── app/                    # Application code
│   ├── src/
│   │   ├── main.py        # FastAPI entry point
│   │   ├── core/
│   │   │   └── config.py  # Reads env vars
│   │   ├── api/           # API routes
│   │   └── models/        # Database models
│   └── requirements.txt
├── etc/
│   └── ssl/               # SSL certificates (if any)
└── tmp/
    └── todo_app.db        # SQLite (if used)

Environment variables loaded from:
- ConfigMap: Non-sensitive config
- Secret: Sensitive credentials
```

### Frontend Pod
```
/
├── app/                    # Next.js app
│   ├── .next/             # Built application
│   ├── public/            # Static files
│   ├── src/
│   │   ├── app/           # App router pages
│   │   └── components/    # React components
│   └── package.json
└── etc/

Environment variables loaded from:
- ConfigMap: API URL
```

---

This architecture document provides a comprehensive view of how all components interact in your Kubernetes deployment. For implementation details, see the other documentation files in this directory.
