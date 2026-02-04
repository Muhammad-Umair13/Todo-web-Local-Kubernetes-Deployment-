---
id: 002
title: Phase IV Kubernetes Constitution
stage: constitution
date: 2026-02-03
surface: agent
model: claude-sonnet-4-5-20250929
feature: none
branch: main
user: user
command: /sp.constitution
labels: ["constitution", "phase-iv", "kubernetes", "minikube", "helm", "docker"]
links:
  spec: null
  ticket: null
  adr: null
  pr: null
files:
  - .specify/memory/constitution.md
tests:
  - null
---

## Prompt

## Phase IV: Local Kubernetes Deployment — Constitution
### Todo Chatbot Hackathon II

---

## Purpose
This constitution defines the **non-negotiable principles, architecture values, technology constraints, and rules** that govern Phase IV. Every agent, skill, and piece of code must obey these. If anything conflicts, this file is the final authority.

---

## Principle 1: Spec-Driven Development Only
- No manual code writing. All implementation is done via Claude Code (Claude CLI).
- Claude Code reads this constitution + the specify + plan + tasks before writing anything.
- Agents and Skills are used to guide Claude Code. No improvisation allowed.

## Principle 2: Containerize Only What Belongs in the Cluster
- **Containerize:** Frontend (Next.js) and Backend (FastAPI + MCP Server)
- **Do NOT containerize:** Neon PostgreSQL (external cloud DB), OpenAI API (external service)
- Neon and OpenAI are connected via environment variables injected as Kubernetes Secrets at runtime

## Principle 3: No Secrets in Code or YAML Files
- DATABASE_URL, OPENAI_API_KEY, BETTER_AUTH_SECRET must NEVER be hard-coded
- All secrets are created via `kubectl create secret` at deploy time
- Helm chart secret templates are comment-only documentation — never applied directly

## Principle 4: Images Are Local Only (No Registry)
- Docker images are built directly into Minikube's internal Docker daemon using `eval $(minikube docker-env)`
- All Kubernetes Deployment templates must use `imagePullPolicy: Never`
- No Docker Hub, no ECR, no GCR — everything is local and offline-capable

## Principle 5: Backend Deploys Before Frontend
- The frontend depends on the backend (API calls)
- Deployment order is always: Secrets → Backend → Frontend
- The Deploy Agent must enforce this order

## Principle 6: Agents Own Specific Stages — No Overlap
- **Docker Agent** owns: Dockerfiles, image builds, local container tests
- **Helm Agent** owns: Chart.yaml, values.yaml, all Kubernetes templates
- **Deploy Agent** owns: kubectl commands, helm install, Minikube verification, final URL
- Each agent reads its matching Skill before doing anything

## Principle 7: Skills Are Read Before Writing
- docker-build SKILL.md must be read before any Dockerfile is written
- helm-chart SKILL.md must be read before any Helm template is written
- minikube-deploy SKILL.md must be read before any kubectl command is run

## Principle 8: Test Before Deploy
- Every Docker image must pass a local `docker run` test before Helm charts are created
- Every Helm chart must pass `helm template` validation before `helm install` is run
- Every deployment must be verified with `kubectl get pods` showing Running status

---

## Technology Stack (Fixed — Do Not Change)

| Layer | Technology | Version / Detail |
|---|---|---|
| Frontend | Next.js | 14, App Router, TypeScript, Tailwind CSS |
| Backend | FastAPI | Python 3.13+, SQLModel ORM, uv package manager |
| AI Layer | OpenAI Agents SDK | Agent + Runner pattern |
| MCP | Official MCP SDK | Exposes task tools: add, list, update, delete, complete |
| Database | Neon Serverless PostgreSQL | External — connected via DATABASE_URL |
| Auth | Better Auth | JWT tokens, shared secret between frontend and backend |
| Container Runtime | Docker Desktop | 4.53+, driver for Minikube |
| Kubernetes (Local) | Minikube | Driver: Docker, Ingress addon enabled |
| Package Manager (K8s) | Helm | v3.16+ |
| AI Dev Assistants | Claude Code (Claude CLI) | Replaces kubectl-ai and kagent |
| Agents | Claude Code Subagents | docker-agent, helm-agent, deploy-agent |
| Skills | Claude Code Skills | docker-build, helm-chart, minikube-deploy |

---

## Project Folder Structure (Fixed)

hackathon-todo/
├── CLAUDE.md
├── .claude/
│   ├── agents/
│   │   ├── docker-agent.md
│   │   ├── helm-agent.md
│   │   └── deploy-agent.md
│   └── skills/
│       ├── docker-build/
│       │   └── SKILL.md
│       ├── helm-chart/
│       │   └── SKILL.md
│       └── minikube-deploy/
│           └── SKILL.md
├── frontend/
├── backend/
├── charts/
│   ├── todo-frontend/
│   └── todo-backend/
└── specs/

---

## Environment Variables (Required at Deploy Time)

| Variable | Used By | Source |
|---|---|---|
| DATABASE_URL | Backend | Neon dashboard → connection string |
| OPENAI_API_KEY | Backend | OpenAI dashboard → API keys |
| BETTER_AUTH_SECRET | Frontend + Backend | Same secret from Phase II/III .env |
| NEXT_PUBLIC_API_URL | Frontend | Auto-set in ConfigMap |

---

## Success Criteria (Phase IV is Complete When)
1. ✅ Both Docker images build without errors and pass local run tests
2. ✅ Both Helm charts pass `helm template` validation
3. ✅ Both pods show "Running" status in `kubectl get pods -n todo-app`
4. ✅ Ingress is accessible — frontend loads at `http://<minikube-ip>/`
5. ✅ Backend API docs accessible

## Response snapshot

Created Phase IV constitution (version 3.0.0) with 8 principles governing Local Kubernetes Deployment:

1. **Spec-Driven Development Only** - All code via Claude Code, no manual coding
2. **Containerize Only What Belongs** - Frontend/Backend only; Neon/OpenAI external
3. **No Secrets in Code** - kubectl create secret at deploy time only
4. **Images Are Local Only** - Minikube internal daemon, imagePullPolicy: Never
5. **Backend Deploys Before Frontend** - Secrets → Backend → Frontend order
6. **Agents Own Specific Stages** - Docker/Helm/Deploy agents with clear boundaries
7. **Skills Are Read Before Writing** - Mandatory skill file review
8. **Test Before Deploy** - Docker run → helm template → kubectl get pods

Major version bump 2.1.0 → 3.0.0 due to complete phase transition from Phase II (Full-Stack Web App) to Phase IV (Local Kubernetes Deployment).

## Outcome

- ✅ Impact: Constitution updated to Phase IV with 8 Kubernetes-focused principles
- 🧪 Tests: N/A (governance document)
- 📁 Files: .specify/memory/constitution.md
- 🔁 Next prompts: /sp.specify, /sp.plan, /sp.tasks for Phase IV feature
- 🧠 Reflection: Successfully transitioned governance from web app development to container orchestration

## Evaluation notes (flywheel)

- Failure modes observed: None
- Graders run and results (PASS/FAIL): N/A
- Prompt variant (if applicable): Standard constitution update
- Next experiment (smallest change to try): Create agents and skills directories if not present
