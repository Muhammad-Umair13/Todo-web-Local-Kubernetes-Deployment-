# Docker Contracts: Phase IV

**Feature**: 001-k8s-deployment
**Date**: 2026-02-03

## Frontend Dockerfile Contract

### Input Requirements
- Build context: `/frontend`
- Required files: `package.json`, `package-lock.json`, `next.config.ts`
- next.config.ts MUST include `output: "standalone"`

### Dockerfile Specification

```dockerfile
# Stage 1: Dependencies
FROM node:20-alpine AS deps
WORKDIR /app
COPY package.json package-lock.json ./
RUN npm ci --only=production

# Stage 2: Builder
FROM node:20-alpine AS builder
WORKDIR /app
COPY --from=deps /app/node_modules ./node_modules
COPY . .
RUN npm run build

# Stage 3: Runner
FROM node:20-alpine AS runner
WORKDIR /app
ENV NODE_ENV=production
ENV PORT=3000

# Copy standalone build
COPY --from=builder /app/.next/standalone ./
COPY --from=builder /app/.next/static ./.next/static
COPY --from=builder /app/public ./public

EXPOSE 3000
CMD ["node", "server.js"]
```

### Output Contract
- Image name: `todo-frontend:latest`
- Exposed port: `3000`
- Entry point: `node server.js`
- Environment variables:
  - `NODE_ENV`: production
  - `PORT`: 3000
  - `NEXT_PUBLIC_API_URL`: injected via ConfigMap

### Build Command
```bash
eval $(minikube docker-env)
docker build -t todo-frontend:latest ./frontend
```

### Validation Command
```bash
# Start container
docker run --rm -d -p 3000:3000 --name test-frontend todo-frontend:latest

# Test endpoint
curl -s http://localhost:3000 | head -20

# Expected: HTML content with Next.js application
# Cleanup
docker stop test-frontend
```

---

## Backend Dockerfile Contract

### Input Requirements
- Build context: `/backend`
- Required files: `pyproject.toml`, `uv.lock`
- Application entry point: `main.py` or configured in pyproject.toml

### Dockerfile Specification

```dockerfile
# Stage 1: Builder
FROM python:3.13-slim AS builder

# Install uv
COPY --from=ghcr.io/astral-sh/uv:latest /uv /bin/uv

WORKDIR /app

# Copy dependency files
COPY pyproject.toml uv.lock ./

# Install dependencies
RUN uv sync --frozen --no-dev

# Stage 2: Runner
FROM python:3.13-slim AS runner
WORKDIR /app

# Copy virtual environment from builder
COPY --from=builder /app/.venv /app/.venv

# Copy application code
COPY . .

# Set environment
ENV PATH="/app/.venv/bin:$PATH"
ENV PYTHONUNBUFFERED=1

EXPOSE 8000

# Run uvicorn bound to 0.0.0.0
CMD ["uvicorn", "main:app", "--host", "0.0.0.0", "--port", "8000"]
```

### Output Contract
- Image name: `todo-backend:latest`
- Exposed port: `8000`
- Entry point: `uvicorn main:app --host 0.0.0.0 --port 8000`
- Environment variables (injected via Secret):
  - `DATABASE_URL`: Neon PostgreSQL connection string
  - `OPENAI_API_KEY`: OpenAI API key
  - `BETTER_AUTH_SECRET`: JWT shared secret

### Build Command
```bash
eval $(minikube docker-env)
docker build -t todo-backend:latest ./backend
```

### Validation Command
```bash
# Start container (without secrets for basic health check)
docker run --rm -d -p 8000:8000 --name test-backend \
  -e DATABASE_URL="postgresql://test:test@localhost/test" \
  -e OPENAI_API_KEY="sk-test" \
  -e BETTER_AUTH_SECRET="test-secret" \
  todo-backend:latest

# Test endpoint
curl -s http://localhost:8000/docs | head -20

# Expected: Swagger UI HTML (FastAPI auto-generated docs)
# Cleanup
docker stop test-backend
```

---

## Image Verification Checklist

### Frontend Image
- [ ] Built successfully without errors
- [ ] Image size < 500MB (standalone should be ~100-200MB)
- [ ] Container starts without errors
- [ ] Port 3000 is accessible
- [ ] curl returns HTML content

### Backend Image
- [ ] Built successfully without errors
- [ ] Image size < 500MB
- [ ] Container starts without errors
- [ ] Port 8000 is accessible
- [ ] /docs endpoint returns Swagger UI

---

## Common Issues and Solutions

### Issue: "next: command not found"
**Cause**: Missing node_modules in final stage
**Solution**: Ensure `COPY --from=builder /app/.next/standalone ./` is correct

### Issue: "No module named 'uvicorn'"
**Cause**: Virtual environment not activated or copied incorrectly
**Solution**: Ensure `ENV PATH="/app/.venv/bin:$PATH"` is set

### Issue: "Cannot connect to Docker daemon"
**Cause**: Shell not configured for Minikube
**Solution**: Run `eval $(minikube docker-env)` before building

### Issue: "Image not found" in Kubernetes
**Cause**: Image built in host Docker, not Minikube Docker
**Solution**: Always run `eval $(minikube docker-env)` first
