---
id: 003
title: Phase IV K8s Task Generation
stage: tasks
date: 2026-02-03
surface: agent
model: claude-sonnet-4-5-20250929
feature: 001-k8s-deployment
branch: 001-k8s-deployment
user: user
command: /sp.tasks
labels: ["tasks", "kubernetes", "docker", "helm", "minikube", "deployment"]
links:
  spec: specs/001-k8s-deployment/spec.md
  ticket: null
  adr: null
  pr: null
files:
  - specs/001-k8s-deployment/tasks.md
tests:
  - null
---

## Prompt

## Phase IV — Tasks for Claude Code

Phase A: Pre-checks (Deploy Agent)
- T-A01: Verify Minikube (minikube status, start if needed, enable ingress, docker-env)
- T-A02: Confirm Phase III Code (check frontend/backend exist, standalone config)

Phase B: Docker Agent — Build Images
- T-B01: Read Skill (docker-build SKILL.md)
- T-B02: Frontend Dockerfile (3-stage, node:20-alpine, port 3000)
- T-B03: Backend Dockerfile (python:3.13-slim, uv, port 8000)
- T-B04: Build Images (eval docker-env, docker build both)
- T-B05: Test Images (docker run + curl tests)

Phase C: Helm Agent — Create Charts
- T-C01: Read Skill (helm-chart SKILL.md)
- T-C02: Frontend Chart (Chart.yaml, values.yaml, templates with Ingress)
- T-C03: Backend Chart (Chart.yaml, values.yaml, templates with Secret ref)
- T-C04: Validate Charts (helm template both)

Phase D: Deploy Agent — Deploy to Minikube
- T-D01: Read Skill (minikube-deploy SKILL.md)
- T-D02: Namespace + Secret (kubectl create namespace, secret)
- T-D03: Deploy Backend (helm install, rollout status)
- T-D04: Deploy Frontend (helm install, rollout status)
- T-D05: Final Verify (kubectl get all, minikube ip, curl tests)

Key Rules:
- Images built inside Minikube only
- imagePullPolicy: Never
- Backend before Frontend
- Secrets via kubectl only

## Response snapshot

Generated comprehensive tasks.md with 51 tasks organized by deployment phase and agent ownership:

**Task Distribution:**
- Phase 1 (Setup): 6 tasks — Minikube pre-checks
- Phase 2 (Docker): 8 tasks — Dockerfiles and image builds
- Phase 3 (Helm): 18 tasks — Chart creation and validation
- Phase 4 (US1 Backend): 7 tasks — Namespace, secret, backend deploy
- Phase 5 (US2 Frontend): 3 tasks — Frontend deploy
- Phase 6 (US3 E2E): 6 tasks — Ingress and verification
- Phase 7 (Polish): 3 tasks — Documentation

**By User Story:**
- US1 (Backend): 15 tasks
- US2 (Frontend): 11 tasks
- US3 (E2E): 7 tasks
- Setup/Foundation: 15 tasks
- Polish: 3 tasks

**Parallel Opportunities:**
- Phase 2: Frontend/Backend Dockerfiles can build in parallel
- Phase 3: Frontend/Backend chart creation can run in parallel
- Phase 7: Documentation tasks can run in parallel

**MVP Scope:** Phases 1-4 (Backend API running on K8s)

## Outcome

- ✅ Impact: Complete task list with 51 actionable tasks ready for execution
- 🧪 Tests: N/A (task generation)
- 📁 Files: specs/001-k8s-deployment/tasks.md
- 🔁 Next prompts: /sp.implement to begin execution, or invoke agents directly
- 🧠 Reflection: Tasks organized by agent ownership with clear dependencies

## Evaluation notes (flywheel)

- Failure modes observed: None - user provided detailed task structure
- Graders run and results (PASS/FAIL): Format validation PASS (all tasks have checkbox, ID, agent label, file paths)
- Prompt variant (if applicable): User-provided task structure converted to standard format
- Next experiment (smallest change to try): None needed - tasks ready for execution
