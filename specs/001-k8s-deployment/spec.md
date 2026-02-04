# Feature Specification: Phase IV — Local Kubernetes Deployment

**Feature Branch**: `001-k8s-deployment`
**Created**: 2026-02-03
**Status**: Draft
**Input**: Containerize the Phase III Todo Chatbot and deploy on Minikube using Docker and Helm charts

## User Scenarios & Testing *(mandatory)*

### User Story 1 - Backend Container Deployment (Priority: P1)

As a DevOps engineer, I need to containerize the FastAPI backend and deploy it to Kubernetes so that the API layer runs reliably in an orchestrated environment with proper secret management.

**Why this priority**: The backend is the foundation — frontend depends on it for API calls. No deployment can succeed without the backend running first.

**Independent Test**: Can be fully tested by deploying only the backend pod and verifying API documentation is accessible at the backend service endpoint.

**Acceptance Scenarios**:

1. **Given** the backend source code exists at `/backend`, **When** I build the Docker image using Minikube's Docker daemon, **Then** the image `todo-backend:latest` is created without errors
2. **Given** the backend Docker image exists, **When** I run the container locally with `docker run`, **Then** `curl localhost:8000/docs` returns the Swagger UI HTML
3. **Given** the Helm chart exists at `/charts/todo-backend`, **When** I run `helm template`, **Then** validation passes with no errors
4. **Given** secrets are created in the `todo-app` namespace, **When** I deploy the backend Helm chart, **Then** the pod reaches `Running` state within 60 seconds

---

### User Story 2 - Frontend Container Deployment (Priority: P2)

As a DevOps engineer, I need to containerize the Next.js frontend and deploy it to Kubernetes so that users can access the Todo application through a web browser.

**Why this priority**: Frontend deployment depends on backend being available. This is the user-facing component that completes the deployment.

**Independent Test**: Can be fully tested by deploying the frontend pod (with backend already running) and verifying the application loads in a browser.

**Acceptance Scenarios**:

1. **Given** the frontend source code exists at `/frontend`, **When** I build the Docker image using Minikube's Docker daemon, **Then** the image `todo-frontend:latest` is created without errors
2. **Given** the frontend Docker image exists, **When** I run the container locally with `docker run`, **Then** `curl localhost:3000` returns HTML content
3. **Given** the Helm chart exists at `/charts/todo-frontend`, **When** I run `helm template`, **Then** validation passes with no errors
4. **Given** the backend is already deployed, **When** I deploy the frontend Helm chart, **Then** the pod reaches `Running` state within 60 seconds

---

### User Story 3 - Ingress and End-to-End Access (Priority: P3)

As an end user, I need to access the Todo application through a single URL so that I can use the chatbot without knowing about the underlying services.

**Why this priority**: This is the final integration step that provides unified access. Requires both backend and frontend to be deployed first.

**Independent Test**: Can be fully tested by accessing `http://<minikube-ip>/` in a browser and completing a full task creation workflow.

**Acceptance Scenarios**:

1. **Given** both frontend and backend pods are running, **When** the Ingress resource is deployed, **Then** it receives an assigned IP address within 30 seconds
2. **Given** Ingress is configured, **When** I access `http://<minikube-ip>/`, **Then** the Todo application frontend loads
3. **Given** Ingress is configured, **When** I access `http://<minikube-ip>/api/docs`, **Then** the Swagger UI loads
4. **Given** the full stack is deployed, **When** I use the chatbot to create a task, **Then** the task is persisted and visible in the task list

---

### Edge Cases

- What happens when Minikube is not running? Deployment MUST fail with a clear error message before attempting any kubectl commands.
- What happens when secrets are not created before deployment? Backend pod MUST fail to start and report missing environment variables.
- What happens when backend is not ready before frontend deployment? Frontend MUST wait or fail gracefully rather than serving errors.
- What happens when Docker daemon is not configured for Minikube? Build MUST fail with instructions to run `eval $(minikube docker-env)`.
- What happens when Ingress addon is not enabled? Ingress resource MUST remain pending with a clear status indicator.

## Requirements *(mandatory)*

### Functional Requirements

#### Docker Containerization

- **FR-001**: System MUST build a Docker image for the Next.js frontend with image name `todo-frontend:latest`
- **FR-002**: Frontend Docker image MUST expose port 3000
- **FR-003**: Frontend Docker build MUST use multi-stage build pattern for optimized image size
- **FR-004**: Frontend Next.js configuration MUST include `output: "standalone"` for container compatibility
- **FR-005**: System MUST build a Docker image for the FastAPI backend with image name `todo-backend:latest`
- **FR-006**: Backend Docker image MUST expose port 8000
- **FR-007**: Backend Docker build MUST use `uv` for dependency management
- **FR-008**: Backend MUST bind uvicorn to `0.0.0.0` for container networking
- **FR-009**: All Docker images MUST be built inside Minikube's Docker daemon using `eval $(minikube docker-env)`
- **FR-010**: System MUST NOT push images to any external registry

#### Helm Charts

- **FR-011**: System MUST create a Helm chart at `/charts/todo-frontend/` containing Deployment, Service, ConfigMap, and Ingress templates
- **FR-012**: System MUST create a Helm chart at `/charts/todo-backend/` containing Deployment, Service, and ConfigMap templates
- **FR-013**: All Helm Deployment templates MUST set `imagePullPolicy: Never`
- **FR-014**: Backend Helm chart MUST load environment variables from a Kubernetes Secret reference
- **FR-015**: Both Helm charts MUST pass `helm template` validation without errors

#### Kubernetes Resources

- **FR-016**: System MUST create a Kubernetes namespace named `todo-app`
- **FR-017**: System MUST create a single Secret named `todo-secrets` in the `todo-app` namespace containing DATABASE_URL, OPENAI_API_KEY, and BETTER_AUTH_SECRET
- **FR-018**: Secret MUST be created using `kubectl create secret` command only (not via Helm)
- **FR-019**: System MUST deploy a single Ingress resource routing `/` to frontend and `/api` to backend
- **FR-020**: Ingress MUST use the Minikube nginx ingress addon
- **FR-021**: All Kubernetes resources MUST be deployed into the `todo-app` namespace

#### Deployment Order

- **FR-022**: System MUST enforce deployment order: Namespace → Secret → Backend → Frontend
- **FR-023**: Each deployment step MUST verify the previous step succeeded before proceeding

#### Agent Compliance

- **FR-024**: Docker Agent MUST read docker-build SKILL.md before creating any Dockerfile
- **FR-025**: Helm Agent MUST read helm-chart SKILL.md before creating any Helm template
- **FR-026**: Deploy Agent MUST read minikube-deploy SKILL.md before running any kubectl command

### Key Entities

- **Docker Image**: Container artifact with name tag, exposed port, and build context (frontend or backend)
- **Helm Chart**: Kubernetes package containing Chart.yaml, values.yaml, and template manifests
- **Kubernetes Secret**: Encrypted key-value store for sensitive environment variables (DATABASE_URL, OPENAI_API_KEY, BETTER_AUTH_SECRET)
- **Kubernetes Namespace**: Isolated environment (`todo-app`) for all deployment resources
- **Ingress**: Traffic routing rules mapping external URLs to internal services

## Success Criteria *(mandatory)*

### Measurable Outcomes

- **SC-001**: Frontend Docker image builds successfully in under 5 minutes
- **SC-002**: Backend Docker image builds successfully in under 3 minutes
- **SC-003**: Running frontend container locally returns HTML content when accessed
- **SC-004**: Running backend container locally returns Swagger UI when accessed at `/docs`
- **SC-005**: Both Helm charts pass template validation with zero errors
- **SC-006**: Both application pods reach Running state within 2 minutes of deployment
- **SC-007**: Ingress resource receives an assigned IP address within 1 minute
- **SC-008**: Application frontend loads successfully when accessed via Ingress URL
- **SC-009**: API documentation loads successfully when accessed via Ingress URL at `/api/docs`
- **SC-010**: End-to-end chatbot workflow (create task via chat) completes successfully

## Scope

### In Scope

- Docker containerization of existing frontend and backend applications
- Helm chart creation for Kubernetes deployment
- Minikube local deployment with nginx ingress
- Kubernetes Secret management via kubectl
- Single-node local cluster deployment

### Out of Scope

- Cloud deployment (AWS, GCP, Azure)
- Container registry usage (Docker Hub, ECR, GCR)
- CI/CD pipeline configuration
- Kafka or Dapr integration
- Monitoring and observability setup
- Horizontal pod autoscaling
- Production-grade security hardening
- Multi-node cluster deployment

## Assumptions

- Phase III application code (frontend and backend) is complete and functional
- Docker Desktop is installed and running (version 4.53+)
- Minikube is installed and can be started with Docker driver
- Helm v3.16+ is installed
- User has access to Neon PostgreSQL connection string
- User has access to OpenAI API key
- User has the BETTER_AUTH_SECRET from Phase II/III
- Local machine has sufficient resources for Minikube (recommended: 4GB RAM, 2 CPUs)

## Dependencies

- **Phase III Completion**: Frontend and backend source code must be functional
- **External Services**: Neon PostgreSQL database must be accessible from Minikube pods
- **External Services**: OpenAI API must be accessible from Minikube pods
- **Local Tools**: Docker Desktop, Minikube, Helm, kubectl must be installed
