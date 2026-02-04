# Docker Build Skill - Phase IV

## Purpose
This skill teaches Claude how to write production-ready Dockerfiles for the Todo App Phase IV project, covering Next.js 14 frontend with multi-stage builds and FastAPI backend with uv package manager.

---

## CRITICAL RULE: Minikube Docker Environment

**ALWAYS run this command BEFORE any `docker build` in a Minikube context:**

```bash
# Windows PowerShell
& minikube -p minikube docker-env --shell powershell | Invoke-Expression

# Linux/macOS
eval $(minikube docker-env)
```

**Why?** This points your Docker CLI to Minikube's internal Docker daemon. Without this:
- Images build in your local Docker, NOT Minikube's Docker
- Kubernetes pods will fail with `ImagePullBackOff` because they can't find the image
- You'll waste time debugging a non-existent image problem

**Verify you're connected to Minikube's Docker:**
```bash
docker images | grep minikube
# Or check DOCKER_HOST env var is set
```

---

## Next.js 14 Multi-Stage Dockerfile

### Critical Requirement: Standalone Output

In `next.config.js`, you MUST have:
```javascript
/** @type {import('next').NextConfig} */
const nextConfig = {
  output: 'standalone',
  // ... other config
}

module.exports = nextConfig
```

**Why standalone?** It creates a minimal production build (~100MB vs ~1GB) with only necessary files.

### Complete Next.js Dockerfile

```dockerfile
# =============================================================================
# Stage 1: Dependencies
# =============================================================================
FROM node:20-alpine AS deps
WORKDIR /app

# Install dependencies only when needed
COPY package.json package-lock.json* ./
RUN npm ci --only=production

# =============================================================================
# Stage 2: Builder
# =============================================================================
FROM node:20-alpine AS builder
WORKDIR /app

# Copy dependencies from deps stage
COPY --from=deps /app/node_modules ./node_modules
COPY . .

# Set build-time environment variables
ARG NEXT_PUBLIC_API_URL
ENV NEXT_PUBLIC_API_URL=${NEXT_PUBLIC_API_URL}

# Build the application
RUN npm run build

# =============================================================================
# Stage 3: Production Runner
# =============================================================================
FROM node:20-alpine AS runner
WORKDIR /app

ENV NODE_ENV=production

# Create non-root user for security
RUN addgroup --system --gid 1001 nodejs
RUN adduser --system --uid 1001 nextjs

# Copy only necessary files from builder
COPY --from=builder /app/public ./public
COPY --from=builder /app/.next/standalone ./
COPY --from=builder /app/.next/static ./.next/static

# Set correct permissions
RUN chown -R nextjs:nodejs /app

USER nextjs

EXPOSE 3000

ENV PORT=3000
ENV HOSTNAME="0.0.0.0"

CMD ["node", "server.js"]
```

### Build Commands for Next.js

```bash
# FIRST: Connect to Minikube Docker
eval $(minikube docker-env)  # or PowerShell equivalent

# Build with API URL for Kubernetes cluster DNS
docker build \
  --build-arg NEXT_PUBLIC_API_URL=http://todo-backend:8000 \
  -t todo-frontend:latest \
  -f frontend/Dockerfile \
  ./frontend

# Verify the image exists in Minikube
docker images | grep todo-frontend
```

### Local Test (Outside Minikube)

```bash
# Run locally to test the container works
docker run -d \
  --name test-frontend \
  -p 3000:3000 \
  -e NEXT_PUBLIC_API_URL=http://localhost:8000 \
  todo-frontend:latest

# Check logs
docker logs test-frontend

# Test it responds
curl http://localhost:3000

# Cleanup
docker stop test-frontend && docker rm test-frontend
```

---

## FastAPI Backend Dockerfile with uv

### Complete FastAPI Dockerfile

```dockerfile
# =============================================================================
# Stage 1: Builder with uv
# =============================================================================
FROM python:3.11-slim AS builder

# Install uv
COPY --from=ghcr.io/astral-sh/uv:latest /uv /usr/local/bin/uv

WORKDIR /app

# Copy dependency files
COPY pyproject.toml uv.lock* ./

# Install dependencies using uv
RUN uv sync --frozen --no-dev --no-install-project

# =============================================================================
# Stage 2: Production Runner
# =============================================================================
FROM python:3.11-slim AS runner

WORKDIR /app

# Create non-root user
RUN groupadd --system --gid 1001 appgroup && \
    useradd --system --uid 1001 --gid appgroup appuser

# Copy virtual environment from builder
COPY --from=builder /app/.venv /app/.venv

# Copy application code
COPY ./src ./src

# Set environment variables
ENV PATH="/app/.venv/bin:$PATH"
ENV PYTHONUNBUFFERED=1
ENV PYTHONDONTWRITEBYTECODE=1

# Change ownership
RUN chown -R appuser:appgroup /app

USER appuser

EXPOSE 8000

# Health check
HEALTHCHECK --interval=30s --timeout=10s --start-period=5s --retries=3 \
  CMD python -c "import urllib.request; urllib.request.urlopen('http://localhost:8000/health')" || exit 1

CMD ["uvicorn", "src.main:app", "--host", "0.0.0.0", "--port", "8000"]
```

### Alternative: Without uv (pip-based)

```dockerfile
FROM python:3.11-slim

WORKDIR /app

# Install dependencies
COPY requirements.txt .
RUN pip install --no-cache-dir -r requirements.txt

# Copy application
COPY ./src ./src

ENV PYTHONUNBUFFERED=1

EXPOSE 8000

CMD ["uvicorn", "src.main:app", "--host", "0.0.0.0", "--port", "8000"]
```

### Build Commands for FastAPI

```bash
# FIRST: Connect to Minikube Docker
eval $(minikube docker-env)

# Build the backend image
docker build \
  -t todo-backend:latest \
  -f backend/Dockerfile \
  ./backend

# Verify image exists
docker images | grep todo-backend
```

### Local Test (Outside Minikube)

```bash
# Run backend locally
docker run -d \
  --name test-backend \
  -p 8000:8000 \
  -e DATABASE_URL=sqlite:///./test.db \
  -e JWT_SECRET=test-secret-key \
  todo-backend:latest

# Check health
curl http://localhost:8000/health

# Check API docs
curl http://localhost:8000/docs

# View logs
docker logs test-backend

# Cleanup
docker stop test-backend && docker rm test-backend
```

---

## Common Mistakes and Fixes

### 1. Image Not Found in Minikube

**Symptom:** `ImagePullBackOff` or `ErrImageNeverPull`

**Cause:** Built image in local Docker, not Minikube's Docker

**Fix:**
```bash
# Run BEFORE building
eval $(minikube docker-env)
# Then rebuild
docker build -t todo-frontend:latest ./frontend
```

### 2. Next.js Build Fails - No Standalone Output

**Symptom:** `.next/standalone` directory doesn't exist

**Cause:** Missing `output: 'standalone'` in next.config.js

**Fix:** Add to `next.config.js`:
```javascript
module.exports = {
  output: 'standalone',
}
```

### 3. NEXT_PUBLIC_ Variables Not Working

**Symptom:** Frontend can't reach backend, API URL is undefined

**Cause:** NEXT_PUBLIC_ vars must be set at BUILD time, not runtime

**Fix:** Use `--build-arg` during docker build:
```bash
docker build --build-arg NEXT_PUBLIC_API_URL=http://todo-backend:8000 ...
```

### 4. Permission Denied Errors

**Symptom:** Container crashes with permission errors

**Cause:** Running as root or wrong file ownership

**Fix:** Ensure Dockerfile has:
```dockerfile
RUN chown -R nextjs:nodejs /app
USER nextjs
```

### 5. uv Lock File Issues

**Symptom:** `uv sync` fails with lock file errors

**Cause:** Missing or outdated uv.lock file

**Fix:**
```bash
# Generate lock file first
cd backend
uv lock
# Then rebuild
```

### 6. Port Already in Use

**Symptom:** Container starts but can't bind to port

**Fix:**
```bash
# Find and kill process using the port
lsof -i :3000  # or :8000
kill -9 <PID>

# Or use a different port
docker run -p 3001:3000 ...
```

### 7. Large Image Size

**Symptom:** Image is 1GB+ instead of ~200MB

**Cause:** Not using multi-stage build or copying node_modules

**Fix:** Use the multi-stage Dockerfile patterns above. Final stage should only have:
- Production dependencies
- Built application files
- No source code or dev dependencies

---

## Quick Reference Commands

```bash
# === Setup ===
eval $(minikube docker-env)           # Connect to Minikube Docker

# === Build ===
docker build -t todo-frontend:latest --build-arg NEXT_PUBLIC_API_URL=http://todo-backend:8000 ./frontend
docker build -t todo-backend:latest ./backend

# === Verify ===
docker images | grep todo             # List todo images
docker inspect todo-frontend:latest   # Image details

# === Test Locally ===
docker run -d -p 3000:3000 --name test-fe todo-frontend:latest
docker run -d -p 8000:8000 --name test-be todo-backend:latest

# === Debug ===
docker logs <container>               # View logs
docker exec -it <container> sh        # Shell into container

# === Cleanup ===
docker stop test-fe test-be
docker rm test-fe test-be
docker rmi todo-frontend:latest todo-backend:latest
```

---

## Checklist Before Building

- [ ] `eval $(minikube docker-env)` executed
- [ ] `next.config.js` has `output: 'standalone'`
- [ ] Build args include `NEXT_PUBLIC_API_URL`
- [ ] Dockerfile uses multi-stage build
- [ ] Non-root user configured
- [ ] Health check endpoint exists in backend (`/health`)
- [ ] `docker images | grep todo` shows images after build
