---
id: 001
title: Phase IV K8s Deployment Spec
stage: spec
date: 2026-02-03
surface: agent
model: claude-sonnet-4-5-20250929
feature: 001-k8s-deployment
branch: 001-k8s-deployment
user: user
command: /sp.specify
labels: ["spec", "kubernetes", "docker", "helm", "minikube", "phase-iv"]
links:
  spec: specs/001-k8s-deployment/spec.md
  ticket: null
  adr: null
  pr: null
files:
  - specs/001-k8s-deployment/spec.md
  - specs/001-k8s-deployment/checklists/requirements.md
tests:
  - null
---

## Prompt

Phase IV — What Must Be Built

Goal
Containerize the Phase III Todo Chatbot (Next.js frontend and FastAPI backend) and deploy both on Minikube using Docker and Helm charts.

Requirements

REQ-01: Dockerize /frontend (Next.js). Image name: todo-frontend:latest. Expose port 3000. Use a multi-stage Docker build. Ensure next.config includes output: "standalone".

REQ-02: Dockerize /backend (FastAPI + MCP). Image name: todo-backend:latest. Expose port 8000. Use uv for dependency management. Bind uvicorn to 0.0.0.0.

REQ-03: Build both Docker images inside the Minikube Docker daemon using eval $(minikube docker-env). Do not push images to any external registry.

REQ-04: Create Helm chart at /charts/todo-frontend/. Chart must include Deployment, Service, ConfigMap, and Ingress. Set imagePullPolicy to Never.

REQ-05: Create Helm chart at /charts/todo-backend/. Chart must include Deployment, Service, and ConfigMap. Environment variables must be loaded from a Kubernetes Secret.

REQ-06: Create a single Kubernetes Secret named todo-secrets in namespace todo-app containing DATABASE_URL, OPENAI_API_KEY, BETTER_AUTH_SECRET. Secret must be created using kubectl only (not Helm).

REQ-07: Use a single Ingress resource. Route / to the frontend service. Route /api to the backend service. Use the Minikube nginx ingress addon.

REQ-08: Each Agent must read and follow its matching Skill before acting. All work must be performed via Claude Code.

REQ-09: All Kubernetes resources must be deployed into the namespace todo-app.

REQ-10: Deployment order must be strictly enforced: Namespace → Secret → Backend → Frontend.

Acceptance Criteria: AC-01 through AC-10 covering Docker builds, container tests, Helm validation, pod status, Ingress, and end-to-end chatbot functionality.

Out of Scope: Cloud deployment, Kafka, Dapr, CI/CD pipelines, and monitoring are explicitly excluded and deferred to Phase V.

## Response snapshot

Created feature specification for Phase IV - Local Kubernetes Deployment with:

**Structure Created:**
- `specs/001-k8s-deployment/spec.md` - Full specification document
- `specs/001-k8s-deployment/checklists/requirements.md` - Quality validation checklist

**Specification Contents:**
- 3 User Stories (P1: Backend, P2: Frontend, P3: Ingress/E2E)
- 26 Functional Requirements across 4 categories:
  - Docker Containerization (FR-001 to FR-010)
  - Helm Charts (FR-011 to FR-015)
  - Kubernetes Resources (FR-016 to FR-021)
  - Deployment Order (FR-022 to FR-023)
  - Agent Compliance (FR-024 to FR-026)
- 10 Measurable Success Criteria
- 5 Edge Cases identified
- Clear Scope boundaries (In/Out)
- Dependencies and Assumptions documented

**Quality Validation:** All checklist items passed - spec ready for planning phase.

## Outcome

- ✅ Impact: Complete specification created for Phase IV Kubernetes deployment
- 🧪 Tests: N/A (specification document)
- 📁 Files: specs/001-k8s-deployment/spec.md, specs/001-k8s-deployment/checklists/requirements.md
- 🔁 Next prompts: /sp.plan to create implementation plan, /sp.tasks to generate task list
- 🧠 Reflection: Comprehensive spec with clear user stories, testable requirements, and measurable outcomes

## Evaluation notes (flywheel)

- Failure modes observed: None - all requirements were clearly specified in user input
- Graders run and results (PASS/FAIL): Quality checklist PASS (all items)
- Prompt variant (if applicable): Standard spec creation
- Next experiment (smallest change to try): None needed - spec is complete
