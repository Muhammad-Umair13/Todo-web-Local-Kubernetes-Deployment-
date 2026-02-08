# Todo AI Chatbot - Phase IV: Local Kubernetes Deployment

A full-stack todo application with AI-powered chatbot assistant, deployed to local Kubernetes (Minikube) using Helm charts. Built with spec-driven development methodology and Claude Code agents.

## Tech Stack

| Layer | Technology | Purpose |
|-------|------------|---------|
| **Frontend** | Next.js 14, TypeScript, Tailwind CSS | User Interface & Client-side Logic |
| **Backend** | FastAPI, SQLModel, Python 3.13+ | API Server & Business Logic |
| **AI/Chatbot** | Google Gemini API (google-genai) | AI-Powered Task Assistant |
| **Database** | Neon Serverless PostgreSQL | Cloud-hosted Data Storage |
| **Authentication** | JWT, bcrypt, Better Auth | Secure User Authentication |
| **Containerization** | Docker | Application Packaging |
| **Orchestration** | Kubernetes (Minikube), Helm 3.16+ | Container Orchestration |
| **AI Development** | Claude Code with Agents & Skills | Development Automation |

## Project Structure

```
todo_phase_IV/
├── frontend/                       # Next.js 14 frontend application
│   ├── src/
│   │   ├── app/
│   │   │   ├── (auth)/             # Auth route group
│   │   │   ├── (dashboard)/        # Dashboard route group
│   │   │   ├── api/                # API routes
│   │   │   ├── chat/               # AI Chatbot interface
│   │   │   ├── dashboard/          # User dashboard page
│   │   │   ├── login/              # Login page
│   │   │   └── signup/             # Signup page
│   │   └── components/
│   │       ├── chatbot/            # Chatbot UI components
│   │       ├── auth/               # Auth components
│   │       ├── layout/             # Layout components
│   │       ├── tasks/              # Task components
│   │       └── ui/                 # Shared UI components
│   └── Dockerfile
│
├── backend/                        # FastAPI backend application
│   ├── src/
│   │   ├── auth/                   # Authentication module
│   │   ├── chatbot/                # AI chatbot service
│   │   ├── core/                   # Config, security, database
│   │   ├── models/                 # SQLModel database models
│   │   ├── routers/                # API route handlers
│   │   ├── schemas/                # Pydantic schemas
│   │   ├── services/               # Business logic services
│   │   ├── database.py             # Database connection
│   │   └── main.py                 # Application entry point
│   ├── alembic/                    # Database migrations
│   ├── tests/                      # Test suite
│   └── Dockerfile
│
├── charts/                         # Helm charts for Kubernetes
│   ├── todo-frontend/              # Frontend Helm chart
│   │   ├── Chart.yaml
│   │   ├── values.yaml
│   │   └── templates/
│   │       ├── deployment.yaml
│   │       ├── service.yaml
│   │       ├── configmap.yaml
│   │       └── ingress.yaml
│   ├── todo-backend/               # Backend Helm chart
│   │   ├── Chart.yaml
│   │   ├── values.yaml
│   │   ├── templates/
│   │   │   ├── deployment.yaml
│   │   │   ├── service.yaml
│   │   │   └── configmap.yaml
│   │   └── backend-secrets.yaml.template
│   └── todo-secrets-template.yaml  # K8s secrets template
│
├── helm/                           # Alternative Helm deployment
│   └── todo-app/                   # Combined app chart
│
├── k8s/                            # Raw Kubernetes manifests
│   ├── backend-config.yaml
│   ├── backend-deployment.yaml
│   ├── frontend-config.yaml
│   └── frontend-deployment.yaml
│
├── specs/                          # Spec-driven development artifacts
│   ├── 001-todo-console-app/       # Phase I: Console app specs
│   ├── 002-todo-web-app/           # Phase II: Web app specs
│   ├── 003-database-schema/        # Database design specs
│   ├── 001-k8s-deployment/         # Phase IV: K8s deployment specs
│   └── 1-todo-ai-chatbot/          # AI chatbot feature specs
│
├── .claude/                        # Claude Code configuration
│   ├── agents/                     # Custom AI agents
│   │   ├── docker-agent.md         # Docker build automation
│   │   ├── helm-chart-generator.md # Helm chart generation
│   │   └── deploy-orchestrator.md  # Deployment orchestration
│   └── skills/                     # Custom skills
│       ├── docker-build/           # Docker build skill
│       ├── helm-chart/             # Helm chart skill
│       └── minikube-deploy/        # Minikube deployment skill
│
├── history/                        # Development history
│   └── prompts/                    # Prompt history records (PHR)
│
├── .specify/                       # SDD templates and scripts
│   ├── memory/                     # Project constitution
│   ├── scripts/                    # Automation scripts
│   └── templates/                  # Document templates
│
├── CLAUDE.md                       # Project instructions for Claude
└── README.md                       # This file
```

## Prerequisites

| Tool | Version | Installation |
|------|---------|--------------|
| Docker Desktop | 4.53+ | [docker.com/products/docker-desktop](https://docker.com/products/docker-desktop) |
| Minikube | Latest | `choco install minikube` or `brew install minikube` |
| kubectl | Latest | Included with Docker Desktop |
| Helm | 3.16+ | `choco install kubernetes-helm` or `brew install helm` |
| Node.js | 20+ | [nodejs.org](https://nodejs.org) |
| Python | 3.13+ | [python.org](https://python.org) |
| pnpm | Latest | `npm install -g pnpm` (optional, npm works too) |

---

## Phase IV: Local Kubernetes Deployment

### 5.1 Quick Start

Follow these steps to deploy the todo application to your local Minikube cluster:

#### Step 1: Start Minikube and Enable Ingress

```bash
# Start Minikube with sufficient resources
minikube start --cpus=4 --memory=8192 --driver=docker

# Enable the ingress addon
minikube addons enable ingress

# Verify ingress is running (wait until ready)
kubectl get pods -n ingress-nginx
```

#### Step 2: Configure Docker Environment

```bash
# Point Docker CLI to Minikube's Docker daemon
# This ensures images are built directly into Minikube
eval $(minikube docker-env)

# Verify you're using Minikube's Docker
docker info | grep -i name
```

> **Windows PowerShell users:** Use `minikube docker-env --shell powershell | Invoke-Expression`

#### Step 3: Build Docker Images

```bash
# Build backend image
cd backend
docker build -t todo-backend:latest .

# Build frontend image
cd ../frontend
docker build -t todo-frontend:latest .

# Verify images exist in Minikube
docker images | grep todo
```

#### Step 4: Create Namespace

```bash
kubectl create namespace todo-app
```

#### Step 5: Create Secrets

```bash
# Copy the template file
cp charts/todo-secrets-template.yaml charts/todo-secrets.yaml

# Edit the file and replace placeholder values with your actual secrets
# See Section 5.2 for required environment variables

# Apply secrets to the cluster
kubectl apply -f charts/todo-secrets.yaml -n todo-app
```

#### Step 6: Deploy Backend with Helm

```bash
helm install todo-backend ./charts/todo-backend -n todo-app
```

#### Step 7: Deploy Frontend with Helm

```bash
helm install todo-frontend ./charts/todo-frontend -n todo-app
```

#### Step 8: Access the Application

```bash
# Get Minikube IP
minikube ip

# Add to hosts file (optional, for todo.local domain)
# Windows: Add to C:\Windows\System32\drivers\etc\hosts
# Linux/Mac: Add to /etc/hosts
# <minikube-ip> todo.local
```

---

### 5.2 Environment Variables

The application requires the following secrets. Copy `charts/todo-secrets-template.yaml` to `charts/todo-secrets.yaml` and fill in your values.

| Variable | Description | Required | How to Get |
|----------|-------------|----------|------------|
| `DATABASE_URL` | Neon PostgreSQL connection string | Yes | [neon.tech](https://neon.tech) |
| `JWT_SECRET` | Secret key for JWT tokens (min 32 chars) | Yes | `openssl rand -base64 32` |
| `GEMINI_API_KEY` | Google Gemini API key for AI chatbot | Yes | [makersuite.google.com](https://makersuite.google.com/app/apikey) |
| `BETTER_AUTH_SECRET` | Auth framework secret | Optional | `openssl rand -base64 32` |

**To encode secrets for Kubernetes:**

```bash
# Encode a value
echo -n "your-secret-value" | base64

# Decode a value (to verify)
echo "encoded-value" | base64 -d
```

---

### 5.3 Verify Deployment

```bash
# Check all pods are running
kubectl get pods -n todo-app

# Expected output:
# NAME                             READY   STATUS    RESTARTS   AGE
# todo-backend-xxxxx-xxxxx         1/1     Running   0          1m
# todo-frontend-xxxxx-xxxxx        1/1     Running   0          1m

# Check services
kubectl get services -n todo-app

# Check ingress
kubectl get ingress -n todo-app

# View pod logs (if needed)
kubectl logs -f deployment/todo-backend -n todo-app
kubectl logs -f deployment/todo-frontend -n todo-app
```

---

### 5.4 Access the App

```bash
# Get Minikube IP address
minikube ip
```

| Endpoint | URL | Description |
|----------|-----|-------------|
| Frontend | `http://<minikube-ip>/` | Main application UI |
| Backend API Docs | `http://<minikube-ip>/api/docs` | Swagger API documentation |
| Health Check | `http://<minikube-ip>/api/health` | Backend health status |

---

### 5.5 Troubleshooting

#### Pods in CrashLoopBackOff

```bash
# Check pod logs for error details
kubectl logs <pod-name> -n todo-app

# Describe pod for events
kubectl describe pod <pod-name> -n todo-app

# Common causes:
# - Missing or incorrect secrets
# - Database connection issues
# - Image not found (ensure imagePullPolicy: Never)
```

#### Ingress Not Working

```bash
# Verify ingress controller is running
kubectl get pods -n ingress-nginx

# Check ingress configuration
kubectl describe ingress -n todo-app

# Wait 1-2 minutes for ingress controller to fully initialize
```

#### Images Not Found

```bash
# Ensure you're using Minikube's Docker daemon
eval $(minikube docker-env)

# Rebuild images
docker build -t todo-backend:latest ./backend
docker build -t todo-frontend:latest ./frontend

# Verify images exist
docker images | grep todo
```

#### Database Connection Issues

```bash
# Verify secrets are correctly applied
kubectl get secrets -n todo-app

# Check if DATABASE_URL is properly set
kubectl get secret todo-secrets -n todo-app -o jsonpath='{.data.DATABASE_URL}' | base64 -d
```

---

## Spec-Driven Development

This project follows the **Spec-Driven Development (SDD)** workflow, where specifications drive implementation.

### Spec Files

| Directory | Purpose |
|-----------|---------|
| `specs/001-todo-console-app/` | Phase I: Console application specs |
| `specs/002-todo-web-app/` | Phase II: Web application specs |
| `specs/003-database-schema/` | Database schema design |
| `specs/001-k8s-deployment/` | Phase IV: Kubernetes deployment specs |
| `specs/1-todo-ai-chatbot/` | AI chatbot feature specs |

Each spec directory contains:
- `spec.md` - Feature requirements and acceptance criteria
- `plan.md` - Architecture decisions and implementation plan
- `tasks.md` - Testable tasks with step-by-step instructions

### Claude Code Agents

| Agent | File | Description |
|-------|------|-------------|
| Docker Agent | `.claude/agents/docker-agent.md` | Automates Docker image building and testing |
| Helm Chart Generator | `.claude/agents/helm-chart-generator.md` | Generates Helm charts for Kubernetes deployments |
| Deploy Orchestrator | `.claude/agents/deploy-orchestrator.md` | Orchestrates full deployment pipeline |

### Claude Code Skills

| Skill | Directory | Description |
|-------|-----------|-------------|
| Docker Build | `.claude/skills/docker-build/` | Build and test Docker images |
| Helm Chart | `.claude/skills/helm-chart/` | Generate and validate Helm charts |
| Minikube Deploy | `.claude/skills/minikube-deploy/` | Deploy applications to Minikube |

---

## Architecture Overview

```
                                    +-------------------+
                                    |     Browser       |
                                    +--------+----------+
                                             |
                                             v
                              +-----------------------------+
                              |    Minikube Ingress         |
                              |    (nginx controller)       |
                              +----+-------------------+----+
                                   |                   |
                        /api/*     |                   |  /*
                                   v                   v
                    +----------------+      +------------------+
                    | todo-backend   |      | todo-frontend    |
                    | Pod (FastAPI)  |      | Pod (Next.js)    |
                    +-------+--------+      +------------------+
                            |
                            v
            +-------------------------------+
            |   Neon Serverless PostgreSQL  |
            |   (External Cloud Database)   |
            +-------------------------------+

    +--------------------------------------------------+
    |              Kubernetes Secrets                  |
    |  (JWT_SECRET, GEMINI_API_KEY, DATABASE_URL)     |
    +--------------------------------------------------+
```

### Key Design Decisions

- **External Database**: Uses Neon Serverless PostgreSQL (no in-cluster database)
- **Ingress Routing**: Single ingress routes `/api/*` to backend, `/*` to frontend
- **Image Pull Policy**: Set to `Never` to use locally-built images in Minikube
- **AI Integration**: Google Gemini API via `google-genai` library for chatbot
- **Authentication**: JWT-based auth with bcrypt password hashing
- **Claude Code Integration**: Development automated with custom agents and skills

> **Note:** This project was developed using Claude Code with agents and skills. Tools like Gordon, kubectl-ai, and kagent were not used, following the hackathon guidelines that Claude Code should replace these tools.

---

## Alternative Deployment Options

### Option A: Raw Kubernetes Manifests

If you prefer not to use Helm, raw K8s manifests are available in the `k8s/` directory:

```bash
kubectl apply -f k8s/ -n todo-app
```

### Option B: Combined Helm Chart

An alternative combined chart is available in `helm/todo-app/`:

```bash
helm install todo-app ./helm/todo-app -n todo-app
```

---

## Useful Commands

```bash
# Start/stop Minikube
minikube start
minikube stop
minikube delete

# Helm operations
helm list -n todo-app
helm upgrade todo-backend ./charts/todo-backend -n todo-app
helm upgrade todo-frontend ./charts/todo-frontend -n todo-app
helm uninstall todo-backend -n todo-app
helm uninstall todo-frontend -n todo-app

# Port forwarding (alternative to ingress)
kubectl port-forward svc/todo-backend 8000:8000 -n todo-app
kubectl port-forward svc/todo-frontend 3000:3000 -n todo-app

# View all resources
kubectl get all -n todo-app

# Open Minikube dashboard
minikube dashboard

# View logs
kubectl logs -f deployment/todo-backend -n todo-app
kubectl logs -f deployment/todo-frontend -n todo-app
```

---

## Local Development

### Backend

```bash
cd backend
python -m venv .venv
source .venv/bin/activate  # Windows: .venv\Scripts\activate
pip install -r requirements.txt
uvicorn src.main:app --reload --port 8000
```

### Frontend

```bash
cd frontend
npm install
npm run dev
```

---

## License & Acknowledgments

This project was developed as part of the **Panaversity Todo Hackathon II - Phase IV**.

### Technologies Used

- [Next.js](https://nextjs.org/) - React framework for the frontend
- [FastAPI](https://fastapi.tiangolo.com/) - Python web framework for the backend
- [Neon](https://neon.tech/) - Serverless PostgreSQL database
- [Google Gemini](https://ai.google.dev/) - AI API for chatbot functionality
- [Minikube](https://minikube.sigs.k8s.io/) - Local Kubernetes cluster
- [Helm](https://helm.sh/) - Kubernetes package manager
- [Claude Code](https://claude.ai/claude-code) - AI-powered development assistant

---

**Happy Deploying!**
