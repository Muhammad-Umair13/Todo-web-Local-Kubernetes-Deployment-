<!--
SYNC IMPACT REPORT
==================
Version change: 2.1.0 → 3.0.0

Major version bump rationale:
- Complete phase transition from Phase II (Full-Stack Web App) to Phase IV (Local Kubernetes Deployment)
- All previous principles replaced with Kubernetes/containerization-focused governance
- Backward incompatible: Phase II development rules no longer apply

Modified principles:
- "Spec-Driven Development First" → "Spec-Driven Development Only" (strengthened)
- "Full-Stack Quality Standard" → REMOVED (replaced by containerization principles)
- "Testing Discipline" → "Test Before Deploy" (refocused to K8s validation)
- "PostgreSQL Persistence Standard" → "Containerize Only What Belongs in the Cluster" (Neon external)
- "API & Frontend Contract" → REMOVED (replaced by agent ownership)
- "Measurable Acceptance Criteria" → "Success Criteria" (K8s-specific)
- "Monorepo Structure" → "Project Folder Structure" (Phase IV layout)
- "JWT Authentication" → REMOVED (handled by Secrets injection)
- "Security & Error Handling" → "No Secrets in Code or YAML Files" (K8s-specific)
- "Phase III Forward Compatibility" → REMOVED (Phase IV is deployment phase)

Added sections:
- Principle 2: Containerize Only What Belongs in the Cluster
- Principle 3: No Secrets in Code or YAML Files
- Principle 4: Images Are Local Only (No Registry)
- Principle 5: Backend Deploys Before Frontend
- Principle 6: Agents Own Specific Stages
- Principle 7: Skills Are Read Before Writing
- Technology Stack (Fixed)
- Environment Variables (Required at Deploy Time)

Removed sections:
- Full-Stack Quality Standard (Phase II specific)
- Testing Discipline (replaced by Test Before Deploy)
- API & Frontend Contract Standard (Phase II specific)
- JWT Authentication & User Isolation (handled by secrets)
- Phase III Forward Compatibility (not applicable)
- Canonical Data Model (Phase II specific)
- Canonical API Contract (Phase II specific)

Templates status:
- .specify/templates/plan-template.md: ✅ Compatible (Constitution Check section generic)
- .specify/templates/spec-template.md: ✅ Compatible (technology-agnostic)
- .specify/templates/tasks-template.md: ✅ Compatible (phase structure aligns)

Follow-up TODOs: None
-->

# Todo Application Constitution
## Phase IV — Local Kubernetes Deployment

---

## I. Spec-Driven Development Only (NON-NEGOTIABLE)

All development MUST follow:

**Constitution → Specify → Plan → Tasks → Implement**

- No manual code writing is allowed.
- All implementation is done via Claude Code (Claude CLI).
- Claude Code reads this constitution + the specify + plan + tasks before writing anything.
- Agents and Skills are used to guide Claude Code. No improvisation allowed.
- All implementations MUST trace back to tasks.
- Specifications are the single source of truth.

Rationale: Prevents ad-hoc development, ensures traceability, enables Claude CLI automation, and maintains consistency across all Phase IV artifacts.

---

## II. Containerize Only What Belongs in the Cluster (NON-NEGOTIABLE)

**Containerize:**
- Frontend (Next.js)
- Backend (FastAPI + MCP Server)

**Do NOT containerize:**
- Neon PostgreSQL (external cloud DB)
- OpenAI API (external service)

External services are connected via environment variables injected as Kubernetes Secrets at runtime.

Rationale: Keeps the cluster focused, reduces complexity, and leverages managed services for database and AI capabilities.

---

## III. No Secrets in Code or YAML Files (NON-NEGOTIABLE)

The following secrets MUST NEVER be hard-coded:
- `DATABASE_URL`
- `OPENAI_API_KEY`
- `BETTER_AUTH_SECRET`

All secrets are created via `kubectl create secret` at deploy time.

Helm chart secret templates are comment-only documentation — never applied directly.

Rationale: Prevents credential leakage, enables secure deployments, and follows Kubernetes security best practices.

---

## IV. Images Are Local Only — No Registry (NON-NEGOTIABLE)

- Docker images MUST be built directly into Minikube's internal Docker daemon using `eval $(minikube docker-env)`
- All Kubernetes Deployment templates MUST use `imagePullPolicy: Never`
- No Docker Hub, no ECR, no GCR — everything is local and offline-capable

Rationale: Simplifies local development, eliminates registry dependencies, and enables fully offline deployments.

---

## V. Backend Deploys Before Frontend (NON-NEGOTIABLE)

The frontend depends on the backend (API calls).

Deployment order is always:
1. Secrets
2. Backend
3. Frontend

The Deploy Agent MUST enforce this order.

Rationale: Ensures service dependencies are available before dependent services start, preventing startup failures.

---

## VI. Agents Own Specific Stages — No Overlap

| Agent | Ownership |
|-------|-----------|
| **Docker Agent** | Dockerfiles, image builds, local container tests |
| **Helm Agent** | Chart.yaml, values.yaml, all Kubernetes templates |
| **Deploy Agent** | kubectl commands, helm install, Minikube verification, final URL |

Each agent MUST read its matching Skill before doing anything.

Rationale: Clear separation of concerns, prevents conflicts, and enables parallel agent development.

---

## VII. Skills Are Read Before Writing (MANDATORY)

| Skill | Must Be Read Before |
|-------|---------------------|
| `docker-build SKILL.md` | Any Dockerfile is written |
| `helm-chart SKILL.md` | Any Helm template is written |
| `minikube-deploy SKILL.md` | Any kubectl command is run |

Rationale: Ensures consistency with established patterns and prevents reinventing solutions.

---

## VIII. Test Before Deploy (MANDATORY)

| Stage | Validation Required |
|-------|---------------------|
| Docker images | MUST pass a local `docker run` test before Helm charts are created |
| Helm charts | MUST pass `helm template` validation before `helm install` is run |
| Deployments | MUST be verified with `kubectl get pods` showing Running status |

Rationale: Catches errors early, prevents failed deployments, and ensures production readiness.

---

# Technology Stack (Fixed — Do Not Change)

| Layer | Technology | Version / Detail |
|-------|------------|------------------|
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

# Project Folder Structure (Fixed)

```
hackathon-todo/
├── CLAUDE.md                        ← Root Claude Code instructions (Phase IV)
├── .claude/
│   ├── agents/
│   │   ├── docker-agent.md          ← Subagent: Dockerfiles + image builds
│   │   ├── helm-agent.md            ← Subagent: Helm chart generation
│   │   └── deploy-agent.md          ← Subagent: Minikube deployment orchestrator
│   └── skills/
│       ├── docker-build/
│       │   └── SKILL.md             ← Skill: Dockerfile patterns for Next.js + FastAPI
│       ├── helm-chart/
│       │   └── SKILL.md             ← Skill: Full Helm chart templates + values
│       └── minikube-deploy/
│           └── SKILL.md             ← Skill: Deploy, verify, troubleshoot on Minikube
├── frontend/                        ← Next.js app (from Phase II/III)
├── backend/                         ← FastAPI + MCP app (from Phase III)
├── charts/
│   ├── todo-frontend/               ← Helm chart (created by Helm Agent)
│   │   ├── Chart.yaml
│   │   ├── values.yaml
│   │   └── templates/
│   └── todo-backend/                ← Helm chart (created by Helm Agent)
│       ├── Chart.yaml
│       ├── values.yaml
│       └── templates/
└── specs/
    └── phase-iv-k8s-deployment/     ← Phase IV specifications
        ├── spec.md
        ├── plan.md
        └── tasks.md
```

---

# Environment Variables (Required at Deploy Time)

| Variable | Used By | Source |
|----------|---------|--------|
| `DATABASE_URL` | Backend | Neon dashboard → connection string |
| `OPENAI_API_KEY` | Backend | OpenAI dashboard → API keys |
| `BETTER_AUTH_SECRET` | Frontend + Backend | Same secret from Phase II/III .env |
| `NEXT_PUBLIC_API_URL` | Frontend | Auto-set in ConfigMap: `http://todo-backend.todo-app.svc.cluster.local:8000` |

---

# Success Criteria (Phase IV is Complete When)

1. ✅ Both Docker images build without errors and pass local run tests
2. ✅ Both Helm charts pass `helm template` validation
3. ✅ Both pods show "Running" status in `kubectl get pods -n todo-app`
4. ✅ Ingress is accessible — frontend loads at `http://<minikube-ip>/`
5. ✅ Backend API docs accessible at `http://<minikube-ip>/api/docs`

---

# Governance

- Constitution overrides all specs, plans, and tasks
- All changes require a Sync Impact Report
- Semantic versioning applies:
  - MAJOR: Phase transitions or principle removals
  - MINOR: New principles or expanded guidance
  - PATCH: Clarifications, typos, non-semantic refinements
- Amendment procedure: Update constitution → run `/sp.constitution` → verify propagation

---

**Version**: 3.0.0
**Phase**: Hackathon II — Phase IV (Local Kubernetes Deployment)
**Status**: Ratified
**Ratification Date**: 2026-02-03
**Last Amended Date**: 2026-02-03
