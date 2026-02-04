---
id: 002
title: Phase IV K8s Implementation Plan
stage: plan
date: 2026-02-03
surface: agent
model: claude-sonnet-4-5-20250929
feature: 001-k8s-deployment
branch: 001-k8s-deployment
user: user
command: /sp.plan
labels: ["plan", "kubernetes", "docker", "helm", "minikube", "architecture"]
links:
  spec: specs/001-k8s-deployment/spec.md
  ticket: null
  adr: null
  pr: null
files:
  - specs/001-k8s-deployment/plan.md
  - specs/001-k8s-deployment/research.md
  - specs/001-k8s-deployment/data-model.md
  - specs/001-k8s-deployment/quickstart.md
  - specs/001-k8s-deployment/contracts/docker-contracts.md
  - specs/001-k8s-deployment/contracts/helm-contracts.md
  - specs/001-k8s-deployment/contracts/k8s-contracts.md
tests:
  - null
---

## Prompt

Phase IV — How It Will Be Built

Architecture

Browser → Ingress (nginx) routes / to Pod todo-frontend (Next.js on port 3000)
Frontend calls backend via cluster DNS
/api is routed to Pod todo-backend (FastAPI + MCP on port 8000)
DATABASE_URL connects to Neon DB (external)
OPENAI_API_KEY connects to OpenAI API (external)

All pods run in the namespace: todo-app
A shared Kubernetes Secret named todo-secrets is used by both pods.

Components:
- todo-frontend:latest: Docker image built from Next.js frontend (Docker Agent)
- todo-backend:latest: Docker image built from FastAPI + MCP backend (Docker Agent)
- /charts/todo-frontend/: Helm chart for frontend (Helm Agent)
- /charts/todo-backend/: Helm chart for backend (Helm Agent)
- Namespace, Secret, Ingress: Kubernetes resources (Deploy Agent)

Agent and Skill Flow:
1. Claude Code initiates the process
2. Deploy Agent reads minikube-deploy SKILL.md and coordinates execution
3. Docker Agent reads docker-build SKILL.md, builds images, tests with docker run
4. Helm Agent reads helm-chart SKILL.md, creates charts, validates with helm template
5. Deploy Agent performs deployment: namespace → secret → backend → frontend → verify

Deploy Sequence (Strict Order):
Step 1: minikube start, enable ingress, load docker-env (Deploy Agent)
Step 2: Write Dockerfiles, build images, test with docker run (Docker Agent)
Step 3: Create Helm charts, validate with helm template (Helm Agent)
Step 4-8: kubectl create namespace, secret, helm install backend, frontend, verify (Deploy Agent)

Key Rules:
- Docker images must be built inside Minikube only
- eval $(minikube docker-env) must always be executed first
- All Kubernetes Deployments must set imagePullPolicy to Never
- Backend must be deployed before frontend
- Secrets must be created using kubectl only
- Frontend reaches backend via http://todo-backend.todo-app.svc.cluster.local:8000

## Response snapshot

Created comprehensive implementation plan for Phase IV with:

**Phase 0: Research (research.md)**
- 7 research questions addressed
- Decisions on: Next.js standalone, uv package manager, Minikube Docker integration, Helm chart structure, K8s secrets, Ingress configuration, inter-service communication

**Phase 1: Design Artifacts**
- data-model.md: 8 Kubernetes resource entities, relationships, validation rules, state transitions
- contracts/docker-contracts.md: Dockerfile specifications for frontend/backend, build/test commands
- contracts/helm-contracts.md: Chart.yaml, values.yaml, all template files for both charts
- contracts/k8s-contracts.md: Namespace, Secret, Service, Ingress specifications with verification commands
- quickstart.md: Complete deployment guide with prerequisites, step-by-step instructions, troubleshooting

**plan.md Highlights**
- Architecture diagram showing full traffic flow
- Agent workflow diagram with clear ownership
- 19-step deploy sequence with dependencies
- Constitution check (all 8 principles PASS)
- Risk analysis with mitigations

## Outcome

- ✅ Impact: Complete implementation plan with all Phase 0/1 artifacts ready for task generation
- 🧪 Tests: N/A (planning documents)
- 📁 Files: 7 files created in specs/001-k8s-deployment/
- 🔁 Next prompts: /sp.tasks to generate actionable task list
- 🧠 Reflection: Comprehensive planning with clear agent boundaries and validation gates

## Evaluation notes (flywheel)

- Failure modes observed: None - user provided detailed architecture in input
- Graders run and results (PASS/FAIL): Constitution check PASS (all 8 principles)
- Prompt variant (if applicable): Standard plan creation with user-provided architecture
- Next experiment (smallest change to try): None needed - plan is complete
