# Research: Phase IV — Local Kubernetes Deployment

**Feature**: 001-k8s-deployment
**Date**: 2026-02-03
**Phase**: 0 (Research)

## Research Questions Addressed

### RQ-001: Next.js Standalone Output for Docker

**Decision**: Use `output: "standalone"` in next.config.ts

**Rationale**:
- Next.js standalone mode creates a minimal production build that includes only necessary files
- Reduces Docker image size significantly (from ~1GB to ~100-200MB)
- Includes a built-in server, eliminating need for `next start` with full node_modules
- Required for multi-stage Docker builds

**Alternatives Considered**:
- Standard build (`next build`): Too large, includes all node_modules
- Export static (`output: "export"`): Doesn't support API routes or server components

**Implementation**:
```typescript
// next.config.ts
const nextConfig = {
  output: "standalone",
  // ... other config
}
```

---

### RQ-002: FastAPI with uv Package Manager in Docker

**Decision**: Use uv for fast, reproducible dependency installation

**Rationale**:
- uv is 10-100x faster than pip for dependency resolution
- Produces deterministic lockfiles (`uv.lock`)
- Supports virtual environments natively
- Compatible with standard pyproject.toml

**Alternatives Considered**:
- pip + requirements.txt: Slower, no lockfile by default
- Poetry: More complex, heavier Docker layer
- PDM: Less mature ecosystem

**Implementation**:
```dockerfile
# Install uv
COPY --from=ghcr.io/astral-sh/uv:latest /uv /bin/uv

# Install dependencies
RUN uv sync --frozen --no-dev
```

---

### RQ-003: Minikube Docker Daemon Integration

**Decision**: Use `eval $(minikube docker-env)` to build images directly into Minikube

**Rationale**:
- Eliminates need for container registry
- Images immediately available to Kubernetes
- Faster iteration cycle (no push/pull)
- Fully offline-capable

**Alternatives Considered**:
- minikube image load: Extra step, slower
- Local registry: Complex setup, unnecessary for local dev
- Docker Hub: Violates "no external registry" constitution principle

**Key Commands**:
```bash
# Configure shell to use Minikube's Docker daemon
eval $(minikube docker-env)

# Verify configuration
docker info | grep "Name:"  # Should show minikube

# Build image (now in Minikube)
docker build -t todo-backend:latest .
```

**Important**: Must run `eval $(minikube docker-env)` in EVERY new shell session before building.

---

### RQ-004: Helm Chart Structure for Microservices

**Decision**: Separate charts for frontend and backend under /charts/

**Rationale**:
- Independent versioning and deployment
- Clear separation of concerns
- Easier rollback per service
- Aligns with agent ownership model

**Alternatives Considered**:
- Monolithic chart with subcharts: More complex, tighter coupling
- Kustomize overlays: Different paradigm, team already using Helm
- Raw YAML manifests: No templating, harder to maintain

**Chart Structure**:
```
charts/
├── todo-frontend/
│   ├── Chart.yaml          # Chart metadata
│   ├── values.yaml         # Default values
│   └── templates/
│       ├── deployment.yaml
│       ├── service.yaml
│       ├── configmap.yaml
│       └── ingress.yaml    # Only in frontend chart
└── todo-backend/
    ├── Chart.yaml
    ├── values.yaml
    └── templates/
        ├── deployment.yaml
        ├── service.yaml
        └── configmap.yaml
```

---

### RQ-005: Kubernetes Secret Management

**Decision**: Create secrets via kubectl, reference by name in Helm charts

**Rationale**:
- Secrets never stored in version control
- Created at deploy time with actual values
- Helm chart only contains reference (secretRef)
- Follows Kubernetes security best practices

**Alternatives Considered**:
- Helm secrets plugin: Requires GPG/SOPS setup
- External Secrets Operator: Overkill for local dev
- Hardcoded in values.yaml: Security violation

**Secret Creation Command**:
```bash
kubectl create secret generic todo-secrets \
  --namespace todo-app \
  --from-literal=DATABASE_URL="postgresql://..." \
  --from-literal=OPENAI_API_KEY="sk-..." \
  --from-literal=BETTER_AUTH_SECRET="..."
```

**Chart Reference**:
```yaml
# deployment.yaml
spec:
  containers:
    - name: todo-backend
      envFrom:
        - secretRef:
            name: todo-secrets
```

---

### RQ-006: Ingress Configuration for Path-Based Routing

**Decision**: Single Ingress resource with path-based routing

**Rationale**:
- Minikube nginx ingress addon provides built-in controller
- Path prefix routing: `/` → frontend, `/api` → backend
- Single entry point simplifies access
- No need for host-based routing in local dev

**Alternatives Considered**:
- Host-based routing: Requires DNS/hosts file modification
- Multiple Ingress resources: More complex, unnecessary
- NodePort services: Less clean, port management overhead

**Ingress Configuration**:
```yaml
apiVersion: networking.k8s.io/v1
kind: Ingress
metadata:
  name: todo-ingress
  annotations:
    nginx.ingress.kubernetes.io/rewrite-target: /$1
spec:
  ingressClassName: nginx
  rules:
    - http:
        paths:
          - path: /api(/|$)(.*)
            pathType: ImplementationSpecific
            backend:
              service:
                name: todo-backend
                port:
                  number: 8000
          - path: /(.*)
            pathType: ImplementationSpecific
            backend:
              service:
                name: todo-frontend
                port:
                  number: 3000
```

---

### RQ-007: Inter-Service Communication

**Decision**: Frontend calls backend via Kubernetes DNS

**Rationale**:
- Kubernetes provides built-in service discovery
- DNS format: `<service>.<namespace>.svc.cluster.local`
- No hardcoded IPs
- Works regardless of pod IP changes

**Service URL**:
```
http://todo-backend.todo-app.svc.cluster.local:8000
```

**Frontend ConfigMap**:
```yaml
data:
  NEXT_PUBLIC_API_URL: "http://todo-backend.todo-app.svc.cluster.local:8000"
```

---

## Technology Decisions Summary

| Area | Decision | Tool/Pattern |
|------|----------|--------------|
| Frontend Build | Standalone output | `output: "standalone"` |
| Backend Dependencies | uv package manager | `uv sync --frozen` |
| Image Distribution | Minikube daemon | `eval $(minikube docker-env)` |
| Chart Structure | Separate per service | `/charts/todo-*` |
| Secrets | kubectl create | `kubectl create secret generic` |
| Routing | Path-based Ingress | nginx ingress addon |
| Service Discovery | Kubernetes DNS | `*.todo-app.svc.cluster.local` |

## NEEDS CLARIFICATION Resolution

All technical unknowns have been resolved through research. No items require user clarification.

## References

- [Next.js Standalone Output](https://nextjs.org/docs/app/api-reference/next-config-js/output)
- [uv Documentation](https://docs.astral.sh/uv/)
- [Minikube Docker Driver](https://minikube.sigs.k8s.io/docs/drivers/docker/)
- [Helm Chart Structure](https://helm.sh/docs/topics/charts/)
- [Kubernetes Secrets](https://kubernetes.io/docs/concepts/configuration/secret/)
- [Nginx Ingress Controller](https://kubernetes.github.io/ingress-nginx/)
