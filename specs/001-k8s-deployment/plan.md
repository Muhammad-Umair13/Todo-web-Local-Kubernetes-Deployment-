# Implementation Plan: Phase IV — Local Kubernetes Deployment

**Branch**: `001-k8s-deployment` | **Date**: 2026-02-03 | **Spec**: [spec.md](./spec.md)
**Input**: Feature specification from `/specs/001-k8s-deployment/spec.md`

## Summary

Containerize the Phase III Todo Chatbot (Next.js frontend and FastAPI backend) and deploy both services on Minikube using Docker and Helm charts. The architecture uses a single nginx Ingress to route traffic, Kubernetes Secrets for sensitive configuration, and enforces strict deployment ordering (Backend before Frontend).

## Technical Context

**Language/Version**: Python 3.13+ (Backend), TypeScript/Node.js 20+ (Frontend)
**Primary Dependencies**: Docker Desktop 4.53+, Minikube (Docker driver), Helm v3.16+, kubectl
**Storage**: Neon Serverless PostgreSQL (external, via DATABASE_URL)
**Testing**: docker run (container validation), helm template (chart validation), kubectl get pods (deployment verification)
**Target Platform**: Local Minikube cluster on Windows/macOS/Linux
**Project Type**: Web application (frontend + backend)
**Performance Goals**: Pods reach Running state within 2 minutes, Ingress assigned IP within 1 minute
**Constraints**: Local-only images (no registry), imagePullPolicy: Never, secrets via kubectl only
**Scale/Scope**: Single-node local cluster, 2 pods (frontend + backend), 1 Ingress

## Constitution Check

*GATE: Must pass before Phase 0 research. Re-check after Phase 1 design.*

| Principle | Status | Evidence |
|-----------|--------|----------|
| I. Spec-Driven Development Only | ✅ PASS | Plan follows Constitution → Spec → Plan → Tasks flow |
| II. Containerize Only What Belongs | ✅ PASS | Only Frontend/Backend containerized; Neon/OpenAI external |
| III. No Secrets in Code or YAML | ✅ PASS | Secrets created via kubectl, not in Helm templates |
| IV. Images Are Local Only | ✅ PASS | Build into Minikube daemon, imagePullPolicy: Never |
| V. Backend Before Frontend | ✅ PASS | Deploy sequence: Namespace → Secret → Backend → Frontend |
| VI. Agents Own Specific Stages | ✅ PASS | Docker/Helm/Deploy agents with clear boundaries |
| VII. Skills Read Before Writing | ✅ PASS | Agents must read matching SKILL.md first |
| VIII. Test Before Deploy | ✅ PASS | docker run → helm template → kubectl verify |

**Gate Result**: ✅ ALL PRINCIPLES SATISFIED — Proceed to Phase 0

## Project Structure

### Documentation (this feature)

```text
specs/001-k8s-deployment/
├── spec.md              # Feature specification
├── plan.md              # This file
├── research.md          # Phase 0 output
├── data-model.md        # Phase 1 output (K8s resource model)
├── quickstart.md        # Phase 1 output (deployment guide)
├── contracts/           # Phase 1 output (K8s manifests schema)
│   ├── docker-contracts.md
│   ├── helm-contracts.md
│   └── k8s-contracts.md
└── tasks.md             # Phase 2 output (/sp.tasks command)
```

### Source Code (repository root)

```text
frontend/                         ← Next.js app (existing from Phase III)
├── Dockerfile                    ← Created by Docker Agent
├── next.config.ts                ← Must include output: "standalone"
└── ...

backend/                          ← FastAPI + MCP app (existing from Phase III)
├── Dockerfile                    ← Created by Docker Agent
├── pyproject.toml                ← Uses uv for dependency management
└── ...

charts/
├── todo-frontend/                ← Created by Helm Agent
│   ├── Chart.yaml
│   ├── values.yaml
│   └── templates/
│       ├── deployment.yaml
│       ├── service.yaml
│       ├── configmap.yaml
│       └── ingress.yaml
└── todo-backend/                 ← Created by Helm Agent
    ├── Chart.yaml
    ├── values.yaml
    └── templates/
        ├── deployment.yaml
        ├── service.yaml
        └── configmap.yaml
```

**Structure Decision**: Web application structure with separate frontend/ and backend/ directories. Helm charts created under /charts/ directory. No source code changes to frontend/backend; only Dockerfiles added.

## Architecture Diagram

```
┌─────────────────────────────────────────────────────────────────────────┐
│                              BROWSER                                     │
└─────────────────────────────────────┬───────────────────────────────────┘
                                      │
                                      ▼
┌─────────────────────────────────────────────────────────────────────────┐
│                     MINIKUBE CLUSTER (todo-app namespace)                │
│  ┌───────────────────────────────────────────────────────────────────┐  │
│  │                    INGRESS (nginx)                                 │  │
│  │         /  →  todo-frontend:3000                                   │  │
│  │       /api →  todo-backend:8000                                    │  │
│  └───────────────────────────────────────────────────────────────────┘  │
│                          │                      │                        │
│                          ▼                      ▼                        │
│  ┌─────────────────────────────┐  ┌─────────────────────────────────┐  │
│  │   SERVICE: todo-frontend    │  │    SERVICE: todo-backend        │  │
│  │        ClusterIP:3000       │  │        ClusterIP:8000           │  │
│  └─────────────┬───────────────┘  └───────────────┬─────────────────┘  │
│                │                                  │                     │
│                ▼                                  ▼                     │
│  ┌─────────────────────────────┐  ┌─────────────────────────────────┐  │
│  │   POD: todo-frontend        │  │    POD: todo-backend            │  │
│  │   Image: todo-frontend:latest│  │   Image: todo-backend:latest    │  │
│  │   Port: 3000                │  │   Port: 8000                    │  │
│  │   ConfigMap: API_URL        │  │   Secret: DATABASE_URL          │  │
│  │                             │  │   Secret: OPENAI_API_KEY        │  │
│  │                             │  │   Secret: BETTER_AUTH_SECRET    │  │
│  └─────────────────────────────┘  └───────────────┬─────────────────┘  │
│                                                   │                     │
│  ┌───────────────────────────────────────────────────────────────────┐  │
│  │              SECRET: todo-secrets                                  │  │
│  │   DATABASE_URL | OPENAI_API_KEY | BETTER_AUTH_SECRET              │  │
│  └───────────────────────────────────────────────────────────────────┘  │
└─────────────────────────────────────────────────────────────────────────┘
                                      │
                    ┌─────────────────┴─────────────────┐
                    ▼                                   ▼
        ┌───────────────────────┐          ┌───────────────────────┐
        │   NEON PostgreSQL     │          │     OPENAI API        │
        │   (External Cloud)    │          │   (External Cloud)    │
        └───────────────────────┘          └───────────────────────┘
```

## Agent Workflow

```
┌─────────────────────────────────────────────────────────────────────────┐
│                         CLAUDE CODE (Orchestrator)                       │
└─────────────────────────────────────┬───────────────────────────────────┘
                                      │
                    ┌─────────────────┼─────────────────┐
                    ▼                 ▼                 ▼
         ┌──────────────────┐ ┌──────────────────┐ ┌──────────────────┐
         │   DOCKER AGENT   │ │   HELM AGENT     │ │  DEPLOY AGENT    │
         │                  │ │                  │ │                  │
         │ Reads:           │ │ Reads:           │ │ Reads:           │
         │ docker-build     │ │ helm-chart       │ │ minikube-deploy  │
         │ SKILL.md         │ │ SKILL.md         │ │ SKILL.md         │
         │                  │ │                  │ │                  │
         │ Creates:         │ │ Creates:         │ │ Executes:        │
         │ - Dockerfiles    │ │ - Chart.yaml     │ │ - minikube start │
         │ - docker build   │ │ - values.yaml    │ │ - kubectl create │
         │ - docker run     │ │ - templates/*    │ │ - helm install   │
         │   (test)         │ │ - helm template  │ │ - kubectl verify │
         │                  │ │   (validate)     │ │                  │
         └──────────────────┘ └──────────────────┘ └──────────────────┘
                │                     │                     │
                └─────────────────────┴─────────────────────┘
                                      │
                              DEPLOYMENT ORDER:
                         1. minikube start + ingress
                         2. Docker builds (parallel OK)
                         3. Helm chart creation (parallel OK)
                         4. kubectl create namespace
                         5. kubectl create secret
                         6. helm install backend
                         7. helm install frontend
                         8. Verify + output URL
```

## Deploy Sequence (Strict Order)

| Step | Command | Agent | Depends On |
|------|---------|-------|------------|
| 1 | `minikube start --driver=docker` | Deploy | None |
| 2 | `minikube addons enable ingress` | Deploy | Step 1 |
| 3 | `eval $(minikube docker-env)` | Deploy | Step 1 |
| 4 | Write `frontend/Dockerfile` | Docker | Step 3 |
| 5 | Write `backend/Dockerfile` | Docker | Step 3 |
| 6 | `docker build -t todo-frontend:latest frontend/` | Docker | Step 4 |
| 7 | `docker build -t todo-backend:latest backend/` | Docker | Step 5 |
| 8 | `docker run --rm -d -p 3000:3000 todo-frontend:latest` (test) | Docker | Step 6 |
| 9 | `docker run --rm -d -p 8000:8000 todo-backend:latest` (test) | Docker | Step 7 |
| 10 | Create `/charts/todo-frontend/` | Helm | Step 8 |
| 11 | Create `/charts/todo-backend/` | Helm | Step 9 |
| 12 | `helm template todo-frontend charts/todo-frontend/` | Helm | Step 10 |
| 13 | `helm template todo-backend charts/todo-backend/` | Helm | Step 11 |
| 14 | `kubectl create namespace todo-app` | Deploy | Step 2 |
| 15 | `kubectl create secret generic todo-secrets -n todo-app` | Deploy | Step 14 |
| 16 | `helm install todo-backend charts/todo-backend/ -n todo-app` | Deploy | Step 13, 15 |
| 17 | `helm install todo-frontend charts/todo-frontend/ -n todo-app` | Deploy | Step 12, 16 |
| 18 | `kubectl get pods -n todo-app` (verify Running) | Deploy | Step 17 |
| 19 | `minikube ip` + output access URL | Deploy | Step 18 |

## Key Configuration

### Frontend ConfigMap
```yaml
NEXT_PUBLIC_API_URL: "http://todo-backend.todo-app.svc.cluster.local:8000"
```

### Backend Secret Reference
```yaml
envFrom:
  - secretRef:
      name: todo-secrets
```

### Ingress Rules
```yaml
rules:
  - http:
      paths:
        - path: /api
          pathType: Prefix
          backend:
            service:
              name: todo-backend
              port:
                number: 8000
        - path: /
          pathType: Prefix
          backend:
            service:
              name: todo-frontend
              port:
                number: 3000
```

## Complexity Tracking

No violations — all design decisions align with constitution principles.

## Risks and Mitigations

| Risk | Impact | Mitigation |
|------|--------|------------|
| Minikube not started | Build fails | Deploy Agent checks `minikube status` first |
| Docker daemon not configured | Images not visible to K8s | Verify `eval $(minikube docker-env)` before build |
| Secrets not created | Backend pod CrashLoopBackOff | Enforce step ordering in Deploy Agent |
| Ingress addon not enabled | No external access | Deploy Agent enables addon before deployment |
| Frontend starts before backend ready | API errors on load | Deploy backend first, verify Running before frontend |

## Post-Design Constitution Re-Check

| Principle | Status | Post-Design Notes |
|-----------|--------|-------------------|
| I. Spec-Driven Development Only | ✅ PASS | All artifacts generated via /sp.plan |
| II. Containerize Only What Belongs | ✅ PASS | Only Frontend/Backend images defined |
| III. No Secrets in Code or YAML | ✅ PASS | Secret created via kubectl, referenced by name only |
| IV. Images Are Local Only | ✅ PASS | imagePullPolicy: Never in all Deployments |
| V. Backend Before Frontend | ✅ PASS | Deploy sequence Steps 16→17 enforce order |
| VI. Agents Own Specific Stages | ✅ PASS | Clear ownership in Agent Workflow diagram |
| VII. Skills Read Before Writing | ✅ PASS | Skill reading is Step 0 for each agent |
| VIII. Test Before Deploy | ✅ PASS | docker run (8-9) before helm (10-13), helm template before install |

**Final Gate**: ✅ DESIGN APPROVED — Ready for Phase 1 artifacts
