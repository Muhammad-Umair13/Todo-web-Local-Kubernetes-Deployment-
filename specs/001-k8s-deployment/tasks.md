# Tasks: Phase IV — Local Kubernetes Deployment

**Input**: Design documents from `/specs/001-k8s-deployment/`
**Prerequisites**: plan.md, spec.md, research.md, data-model.md, contracts/

**Organization**: Tasks are grouped by agent and deployment phase to enable clear ownership and sequential execution where required.

## Format: `[ID] [P?] [Agent?] Description`

- **[P]**: Can run in parallel (different files, no dependencies)
- **[Agent]**: Which agent owns this task (Deploy, Docker, Helm)
- Include exact file paths and commands in descriptions

## Path Conventions

- **Frontend**: `frontend/` (Next.js application)
- **Backend**: `backend/` (FastAPI + MCP application)
- **Charts**: `charts/todo-frontend/`, `charts/todo-backend/`
- **Skills**: `.claude/skills/*/SKILL.md`

---

## Phase 1: Setup — Pre-checks (Deploy Agent)

**Purpose**: Verify environment prerequisites before any build or deployment work

**⚠️ CRITICAL**: No Docker or Helm work can begin until this phase is complete

- [x] T001 [Deploy] Verify Minikube status by running `minikube status`; if not running, start with `minikube start --driver=docker`
- [x] T002 [Deploy] Enable Minikube ingress addon by running `minikube addons enable ingress`
- [x] T003 [Deploy] Configure shell for Minikube Docker daemon by running `eval $(minikube docker-env)` and verify with `docker info | grep "Name:"`
- [x] T004 [Deploy] Verify frontend source exists at `frontend/` directory with package.json present
- [x] T005 [Deploy] Verify backend source exists at `backend/` directory with pyproject.toml present
- [x] T006 [Deploy] Check frontend/next.config.ts contains `output: "standalone"`; if missing, add configuration

**Checkpoint**: Environment ready — Docker Agent can now begin image creation

---

## Phase 2: Docker Agent — Build Images (User Story 1 & 2 Foundation)

**Purpose**: Create and validate Docker images for both services

**⚠️ CRITICAL**: Skill MUST be read before any Dockerfile is written (Constitution Principle VII)

### Skill Loading

- [x] T007 [Docker] Read docker-build skill from `.claude/skills/docker-build/SKILL.md`

### Backend Dockerfile (US1)

- [x] T008 [Docker] [US1] Write backend Dockerfile at `backend/Dockerfile` with python:3.13-slim base, uv for dependencies, uvicorn bound to 0.0.0.0:8000
- [x] T009 [Docker] [US1] Build backend image by running `docker build -t todo-backend:latest ./backend`
- [x] T010 [Docker] [US1] Test backend container by running `docker run --rm -d -p 8000:8000 -e DATABASE_URL=test -e OPENAI_API_KEY=test -e BETTER_AUTH_SECRET=test --name test-backend todo-backend:latest` then `curl http://localhost:8000/docs` then `docker stop test-backend`

### Frontend Dockerfile (US2)

- [x] T011 [P] [Docker] [US2] Write frontend Dockerfile at `frontend/Dockerfile` with node:20-alpine base, 3-stage build (deps → builder → runner), EXPOSE 3000
- [x] T012 [Docker] [US2] Build frontend image by running `docker build -t todo-frontend:latest ./frontend`
- [x] T013 [Docker] [US2] Test frontend container by running `docker run --rm -d -p 3000:3000 --name test-frontend todo-frontend:latest` then `curl http://localhost:3000` then `docker stop test-frontend`

### Image Verification

- [x] T014 [Docker] Verify both images exist in Minikube by running `docker images | grep todo-`

**Checkpoint**: Both Docker images built and tested — Helm Agent can now begin chart creation

---

## Phase 3: Helm Agent — Create Charts (User Story 1 & 2 Infrastructure)

**Purpose**: Create Kubernetes deployment manifests via Helm charts

**⚠️ CRITICAL**: Skill MUST be read before any Helm template is written (Constitution Principle VII)

### Skill Loading

- [x] T015 [Helm] Read helm-chart skill from `.claude/skills/helm-chart/SKILL.md`

### Backend Chart (US1)

- [x] T016 [Helm] [US1] Create backend chart directory structure at `charts/todo-backend/`
- [x] T017 [Helm] [US1] Write Chart.yaml at `charts/todo-backend/Chart.yaml` with apiVersion v2, name todo-backend, version 0.1.0
- [x] T018 [Helm] [US1] Write values.yaml at `charts/todo-backend/values.yaml` with image todo-backend:latest, pullPolicy Never, port 8000, secret name todo-secrets
- [x] T019 [Helm] [US1] Write _helpers.tpl at `charts/todo-backend/templates/_helpers.tpl` with name, fullname, labels, and selectorLabels helpers
- [x] T020 [Helm] [US1] Write deployment.yaml at `charts/todo-backend/templates/deployment.yaml` with imagePullPolicy Never, envFrom secretRef todo-secrets, containerPort 8000
- [x] T021 [Helm] [US1] Write service.yaml at `charts/todo-backend/templates/service.yaml` with ClusterIP type, port 8000
- [x] T022 [Helm] [US1] Write configmap.yaml at `charts/todo-backend/templates/configmap.yaml` with LOG_LEVEL info

### Frontend Chart (US2)

- [x] T023 [P] [Helm] [US2] Create frontend chart directory structure at `charts/todo-frontend/`
- [x] T024 [P] [Helm] [US2] Write Chart.yaml at `charts/todo-frontend/Chart.yaml` with apiVersion v2, name todo-frontend, version 0.1.0
- [x] T025 [P] [Helm] [US2] Write values.yaml at `charts/todo-frontend/values.yaml` with image todo-frontend:latest, pullPolicy Never, port 3000, API URL config
- [x] T026 [P] [Helm] [US2] Write _helpers.tpl at `charts/todo-frontend/templates/_helpers.tpl` with name, fullname, labels, and selectorLabels helpers
- [x] T027 [Helm] [US2] Write deployment.yaml at `charts/todo-frontend/templates/deployment.yaml` with imagePullPolicy Never, envFrom configMapRef, containerPort 3000
- [x] T028 [Helm] [US2] Write service.yaml at `charts/todo-frontend/templates/service.yaml` with ClusterIP type, port 3000
- [x] T029 [Helm] [US2] Write configmap.yaml at `charts/todo-frontend/templates/configmap.yaml` with NEXT_PUBLIC_API_URL set to http://todo-backend.todo-app.svc.cluster.local:8000

### Ingress (US3)

- [x] T030 [Helm] [US3] Write ingress.yaml at `charts/todo-frontend/templates/ingress.yaml` with nginx class, path / to frontend:3000, path /api to backend:8000

### Chart Validation

- [x] T031 [Helm] Validate backend chart by running `helm template todo-backend ./charts/todo-backend/` and verify exit code 0
- [x] T032 [Helm] Validate frontend chart by running `helm template todo-frontend ./charts/todo-frontend/` and verify exit code 0

**Checkpoint**: Both Helm charts created and validated — Deploy Agent can now begin Kubernetes deployment

---

## Phase 4: Deploy Agent — User Story 1 - Backend Deployment (Priority: P1) 🎯 MVP

**Goal**: Deploy backend pod with secrets, verify API documentation accessible

**Independent Test**: `curl http://<backend-service-ip>:8000/docs` returns Swagger UI

**⚠️ CRITICAL**: Skill MUST be read before any kubectl command is run (Constitution Principle VII)

### Skill Loading

- [x] T033 [Deploy] Read minikube-deploy skill from `.claude/skills/minikube-deploy/SKILL.md`

### Namespace and Secret

- [x] T034 [Deploy] [US1] Create Kubernetes namespace by running `kubectl create namespace todo-app`
- [x] T035 [Deploy] [US1] Create Kubernetes secret by running `kubectl create secret generic todo-secrets -n todo-app --from-literal=DATABASE_URL="<value>" --from-literal=OPENAI_API_KEY="<value>" --from-literal=BETTER_AUTH_SECRET="<value>"`
- [x] T036 [Deploy] [US1] Verify secret exists by running `kubectl get secret todo-secrets -n todo-app`

### Backend Deployment

- [x] T037 [Deploy] [US1] Install backend Helm chart by running `helm install todo-backend ./charts/todo-backend -n todo-app --wait --timeout 2m`
- [x] T038 [Deploy] [US1] Verify backend pod is Running by running `kubectl get pods -n todo-app -l app.kubernetes.io/name=todo-backend`
- [x] T039 [Deploy] [US1] Verify backend service exists by running `kubectl get svc todo-backend -n todo-app`

**Checkpoint**: Backend deployed and running — User Story 1 complete, can proceed to User Story 2

---

## Phase 5: Deploy Agent — User Story 2 - Frontend Deployment (Priority: P2)

**Goal**: Deploy frontend pod with ConfigMap, verify application accessible

**Independent Test**: `curl http://<frontend-service-ip>:3000` returns HTML

**Depends On**: Phase 4 (US1) must be complete — frontend needs backend running

### Frontend Deployment

- [x] T040 [Deploy] [US2] Install frontend Helm chart by running `helm install todo-frontend ./charts/todo-frontend -n todo-app --wait --timeout 2m`
- [x] T041 [Deploy] [US2] Verify frontend pod is Running by running `kubectl get pods -n todo-app -l app.kubernetes.io/name=todo-frontend`
- [x] T042 [Deploy] [US2] Verify frontend service exists by running `kubectl get svc todo-frontend -n todo-app`

**Checkpoint**: Frontend deployed and running — User Story 2 complete, can proceed to User Story 3

---

## Phase 6: Deploy Agent — User Story 3 - Ingress & E2E Verification (Priority: P3)

**Goal**: Configure Ingress routing and verify end-to-end application access

**Independent Test**: `curl http://<minikube-ip>/` loads frontend, `curl http://<minikube-ip>/api/docs` loads Swagger UI

**Depends On**: Phase 4 (US1) and Phase 5 (US2) must be complete

### Ingress Verification

- [x] T043 [Deploy] [US3] Verify Ingress resource exists by running `kubectl get ingress -n todo-app`
- [x] T044 [Deploy] [US3] Wait for Ingress IP assignment by running `kubectl get ingress -n todo-app --watch` until ADDRESS is populated
- [x] T045 [Deploy] [US3] Get Minikube IP by running `minikube ip`

### End-to-End Testing

- [x] T046 [Deploy] [US3] Test frontend access by running `curl http://<minikube-ip>/` and verify HTML response
- [x] T047 [Deploy] [US3] Test backend API access by running `curl http://<minikube-ip>/api/docs` and verify Swagger UI response
- [x] T048 [Deploy] [US3] Print final access URLs: Frontend at `http://<minikube-ip>/` and API docs at `http://<minikube-ip>/api/docs`

**Checkpoint**: Full deployment complete — Phase IV success criteria met

---

## Phase 7: Polish & Documentation

**Purpose**: Final cleanup and documentation updates

- [ ] T049 [P] Update quickstart.md in `specs/001-k8s-deployment/quickstart.md` with actual Minikube IP and verified commands
- [ ] T050 [P] Verify all pods healthy by running `kubectl get all -n todo-app`
- [ ] T051 Document any issues encountered and resolutions in `specs/001-k8s-deployment/deployment-notes.md`

---

## Dependencies & Execution Order

### Phase Dependencies

```
Phase 1 (Setup)
    │
    ▼
Phase 2 (Docker)
    │
    ▼
Phase 3 (Helm)
    │
    ▼
Phase 4 (US1: Backend) ──────► MVP Complete
    │
    ▼
Phase 5 (US2: Frontend)
    │
    ▼
Phase 6 (US3: E2E)
    │
    ▼
Phase 7 (Polish)
```

### User Story Dependencies

| Story | Depends On | Can Start After |
|-------|------------|-----------------|
| US1 (Backend) | Phase 1-3 | Phase 3 complete |
| US2 (Frontend) | US1 complete | Phase 4 complete |
| US3 (E2E) | US1 + US2 complete | Phase 5 complete |

### Within-Phase Parallel Opportunities

- **Phase 2**: T011 (Frontend Dockerfile) can run parallel to T008-T010 (Backend Dockerfile)
- **Phase 3**: T023-T026 (Frontend Chart setup) can run parallel to T016-T022 (Backend Chart)
- **Phase 7**: T049-T050 can run in parallel

---

## Parallel Execution Examples

### Phase 2: Docker Builds

```bash
# Terminal 1 - Backend (T008-T010)
docker build -t todo-backend:latest ./backend
docker run --rm -d -p 8000:8000 ... --name test-backend todo-backend:latest
curl http://localhost:8000/docs
docker stop test-backend

# Terminal 2 - Frontend (T011-T013) — CAN RUN IN PARALLEL
docker build -t todo-frontend:latest ./frontend
docker run --rm -d -p 3000:3000 --name test-frontend todo-frontend:latest
curl http://localhost:3000
docker stop test-frontend
```

### Phase 3: Helm Chart Creation

```bash
# Terminal 1 - Backend Chart (T016-T022)
mkdir -p charts/todo-backend/templates
# Write Chart.yaml, values.yaml, templates/*

# Terminal 2 - Frontend Chart (T023-T029) — CAN RUN IN PARALLEL
mkdir -p charts/todo-frontend/templates
# Write Chart.yaml, values.yaml, templates/*
```

---

## Implementation Strategy

### MVP Scope (User Story 1 Only)

Completing Phases 1-4 delivers a working backend API on Kubernetes:
- ✅ Minikube running with ingress
- ✅ Backend Docker image built and tested
- ✅ Backend Helm chart validated
- ✅ Backend pod running in todo-app namespace
- ✅ API docs accessible via port-forward

### Incremental Delivery

| Milestone | Phases | Deliverable |
|-----------|--------|-------------|
| MVP | 1-4 | Backend API running on K8s |
| Full Stack | 1-5 | Backend + Frontend running |
| Production Ready | 1-7 | Full deployment with Ingress |

---

## Quick Reference

| Task | Phase | Agent | User Story | What |
|------|-------|-------|------------|------|
| T001-T006 | 1 | Deploy | - | Pre-checks |
| T007 | 2 | Docker | - | Read skill |
| T008-T010 | 2 | Docker | US1 | Backend Docker |
| T011-T013 | 2 | Docker | US2 | Frontend Docker |
| T014 | 2 | Docker | - | Verify images |
| T015 | 3 | Helm | - | Read skill |
| T016-T022 | 3 | Helm | US1 | Backend chart |
| T023-T029 | 3 | Helm | US2 | Frontend chart |
| T030 | 3 | Helm | US3 | Ingress |
| T031-T032 | 3 | Helm | - | Validate charts |
| T033 | 4 | Deploy | - | Read skill |
| T034-T039 | 4 | Deploy | US1 | Backend deploy |
| T040-T042 | 5 | Deploy | US2 | Frontend deploy |
| T043-T048 | 6 | Deploy | US3 | Ingress + E2E |
| T049-T051 | 7 | Deploy | - | Polish |

**Total Tasks**: 51
**User Story 1 Tasks**: 15 (T008-T010, T016-T022, T034-T039)
**User Story 2 Tasks**: 11 (T011-T013, T023-T029, T040-T042)
**User Story 3 Tasks**: 7 (T030, T043-T048)
**Setup/Foundation Tasks**: 15 (T001-T007, T014-T015, T031-T033)
**Polish Tasks**: 3 (T049-T051)
