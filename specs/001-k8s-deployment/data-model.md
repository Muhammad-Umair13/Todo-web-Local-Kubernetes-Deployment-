# Data Model: Phase IV — Local Kubernetes Deployment

**Feature**: 001-k8s-deployment
**Date**: 2026-02-03
**Phase**: 1 (Design)

## Overview

Phase IV does not introduce new application data models. Instead, it defines **Kubernetes resource models** that describe the infrastructure configuration for deploying the existing Todo application.

## Kubernetes Resource Entities

### 1. Docker Image

| Attribute | Type | Description |
|-----------|------|-------------|
| name | string | Image name (e.g., `todo-frontend`) |
| tag | string | Image tag (e.g., `latest`) |
| context | path | Build context directory |
| port | integer | Exposed container port |
| dockerfile | path | Path to Dockerfile |

**Instances**:
- `todo-frontend:latest` — Context: `/frontend`, Port: 3000
- `todo-backend:latest` — Context: `/backend`, Port: 8000

---

### 2. Helm Chart

| Attribute | Type | Description |
|-----------|------|-------------|
| name | string | Chart name |
| version | semver | Chart version |
| appVersion | string | Application version being deployed |
| path | path | Chart directory location |
| templates | list | Template files included |

**Instances**:
- `todo-frontend` — Path: `/charts/todo-frontend/`
- `todo-backend` — Path: `/charts/todo-backend/`

---

### 3. Kubernetes Namespace

| Attribute | Type | Description |
|-----------|------|-------------|
| name | string | Namespace identifier |
| labels | map | Metadata labels |

**Instance**:
- Name: `todo-app`

---

### 4. Kubernetes Secret

| Attribute | Type | Description |
|-----------|------|-------------|
| name | string | Secret identifier |
| namespace | string | Owning namespace |
| type | string | Secret type (Opaque) |
| data | map | Key-value pairs (base64 encoded) |

**Instance**:
- Name: `todo-secrets`
- Namespace: `todo-app`
- Keys: `DATABASE_URL`, `OPENAI_API_KEY`, `BETTER_AUTH_SECRET`

---

### 5. Kubernetes ConfigMap

| Attribute | Type | Description |
|-----------|------|-------------|
| name | string | ConfigMap identifier |
| namespace | string | Owning namespace |
| data | map | Key-value configuration pairs |

**Instances**:
- `todo-frontend-config` — Contains: `NEXT_PUBLIC_API_URL`
- `todo-backend-config` — Contains: runtime configuration (if needed)

---

### 6. Kubernetes Deployment

| Attribute | Type | Description |
|-----------|------|-------------|
| name | string | Deployment identifier |
| namespace | string | Owning namespace |
| replicas | integer | Number of pod replicas |
| image | string | Container image reference |
| imagePullPolicy | enum | Never / Always / IfNotPresent |
| containerPort | integer | Port exposed by container |
| envFrom | list | ConfigMap/Secret references |

**Instances**:
- `todo-frontend` — Image: `todo-frontend:latest`, Port: 3000, Replicas: 1
- `todo-backend` — Image: `todo-backend:latest`, Port: 8000, Replicas: 1

---

### 7. Kubernetes Service

| Attribute | Type | Description |
|-----------|------|-------------|
| name | string | Service identifier |
| namespace | string | Owning namespace |
| type | enum | ClusterIP / NodePort / LoadBalancer |
| port | integer | Service port |
| targetPort | integer | Container port |
| selector | map | Pod label selector |

**Instances**:
- `todo-frontend` — Type: ClusterIP, Port: 3000
- `todo-backend` — Type: ClusterIP, Port: 8000

---

### 8. Kubernetes Ingress

| Attribute | Type | Description |
|-----------|------|-------------|
| name | string | Ingress identifier |
| namespace | string | Owning namespace |
| ingressClassName | string | Ingress controller class |
| rules | list | Routing rules |
| annotations | map | Controller-specific config |

**Instance**:
- Name: `todo-ingress`
- Class: `nginx`
- Rules: `/` → frontend, `/api` → backend

---

## Entity Relationships

```
┌─────────────────┐
│    Namespace    │
│   (todo-app)    │
└────────┬────────┘
         │ contains
         ▼
┌────────────────────────────────────────────────────────────┐
│                                                            │
│  ┌──────────┐    ┌──────────┐    ┌──────────┐             │
│  │  Secret  │    │ConfigMap │    │ConfigMap │             │
│  │(secrets) │    │(frontend)│    │(backend) │             │
│  └────┬─────┘    └────┬─────┘    └────┬─────┘             │
│       │               │               │                    │
│       │ referenced by │               │                    │
│       │               ▼               ▼                    │
│       │        ┌────────────┐  ┌────────────┐             │
│       └───────►│ Deployment │  │ Deployment │             │
│                │ (frontend) │  │ (backend)  │◄────────────┤
│                └─────┬──────┘  └─────┬──────┘             │
│                      │               │                    │
│                      │ selected by   │                    │
│                      ▼               ▼                    │
│                ┌────────────┐  ┌────────────┐             │
│                │  Service   │  │  Service   │             │
│                │ (frontend) │  │ (backend)  │             │
│                └─────┬──────┘  └─────┬──────┘             │
│                      │               │                    │
│                      └───────┬───────┘                    │
│                              │ routed by                  │
│                              ▼                            │
│                       ┌────────────┐                      │
│                       │  Ingress   │                      │
│                       │  (nginx)   │                      │
│                       └────────────┘                      │
│                                                            │
└────────────────────────────────────────────────────────────┘
```

## Resource Dependencies

| Resource | Depends On | Must Exist Before |
|----------|------------|-------------------|
| Namespace | None | All other resources |
| Secret | Namespace | Backend Deployment |
| ConfigMap (frontend) | Namespace | Frontend Deployment |
| ConfigMap (backend) | Namespace | Backend Deployment |
| Deployment (backend) | Secret, ConfigMap | Service (backend) |
| Deployment (frontend) | ConfigMap, Backend Service | Service (frontend) |
| Service (backend) | Deployment (backend) | Ingress |
| Service (frontend) | Deployment (frontend) | Ingress |
| Ingress | Both Services | External Access |

## Validation Rules

### Docker Images
- Image name MUST match pattern: `todo-(frontend|backend):latest`
- Port MUST be 3000 (frontend) or 8000 (backend)
- Build context MUST be `/frontend` or `/backend`

### Helm Charts
- Chart.yaml MUST include `apiVersion: v2`
- values.yaml MUST define `image.repository`, `image.tag`, `image.pullPolicy`
- All templates MUST be valid Kubernetes YAML

### Kubernetes Resources
- All resources MUST be in namespace `todo-app`
- Secret `todo-secrets` MUST contain exactly 3 keys
- Deployments MUST set `imagePullPolicy: Never`
- Services MUST use type `ClusterIP`
- Ingress MUST use `ingressClassName: nginx`

## State Transitions

### Deployment Lifecycle

```
Pending → ContainerCreating → Running → [Terminating → Terminated]
                   │
                   └── CrashLoopBackOff (if secret missing or image error)
```

### Pod States During Deployment

1. **Pending**: Pod scheduled, waiting for resources
2. **ContainerCreating**: Pulling image (skipped with `imagePullPolicy: Never`), mounting volumes
3. **Running**: All containers started successfully
4. **CrashLoopBackOff**: Container repeatedly failing (check logs)

### Expected Final State

| Resource | Status |
|----------|--------|
| Namespace | Active |
| Secret | Created |
| ConfigMaps | Created |
| Deployments | Available (1/1 ready) |
| Services | Active |
| Ingress | ADDRESS assigned |
| Pods | Running (2/2) |
