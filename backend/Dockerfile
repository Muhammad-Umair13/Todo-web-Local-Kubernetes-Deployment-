# =============================================================================
# Phase IV Backend Dockerfile
# Multi-stage build for FastAPI with Poetry
# =============================================================================

# =============================================================================
# Stage 1: Builder - Install dependencies with Poetry
# =============================================================================
FROM python:3.13-slim AS builder

# Set environment variables for Poetry
ENV POETRY_HOME="/opt/poetry" \
    POETRY_VIRTUALENVS_IN_PROJECT=true \
    POETRY_NO_INTERACTION=1 \
    POETRY_VIRTUALENVS_CREATE=true

# Add Poetry to PATH
ENV PATH="$POETRY_HOME/bin:$PATH"

WORKDIR /app

# Install Poetry
RUN pip install --no-cache-dir poetry==1.8.4

# Copy dependency files first for better layer caching
COPY pyproject.toml poetry.lock* ./

# Install dependencies (without dev dependencies)
# --no-root: Don't install the project itself yet
# Use --no-cache if lock file doesn't exist
RUN poetry lock --no-update || true && \
    poetry install --only=main --no-root --no-interaction

# Copy application source code
COPY ./src ./src

# Copy Alembic migration files
COPY ./alembic ./alembic
COPY ./alembic.ini ./alembic.ini

# Copy startup script
COPY ./start.sh ./start.sh

# Install the project package
RUN poetry install --only=main --no-interaction

# =============================================================================
# Stage 2: Production Runner
# =============================================================================
FROM python:3.13-slim AS runner

WORKDIR /app

# Create non-root user for security
RUN groupadd --system --gid 1001 appgroup && \
    useradd --system --uid 1001 --gid appgroup appuser

# Copy virtual environment from builder stage
COPY --from=builder /app/.venv /app/.venv

# Copy application source code
COPY --from=builder /app/src ./src

# Copy Alembic files from builder
COPY --from=builder /app/alembic ./alembic
COPY --from=builder /app/alembic.ini ./alembic.ini

# Copy startup script from builder
COPY --from=builder /app/start.sh ./start.sh

# Set environment variables
ENV PATH="/app/.venv/bin:$PATH" \
    PYTHONUNBUFFERED=1 \
    PYTHONDONTWRITEBYTECODE=1 \
    PYTHONPATH="/app"

# Make startup script executable
RUN chmod +x /app/start.sh

# Set correct ownership
RUN chown -R appuser:appgroup /app

# Switch to non-root user
USER appuser

# Expose the application port
EXPOSE 8000

# Health check for container orchestration
HEALTHCHECK --interval=30s --timeout=10s --start-period=5s --retries=3 \
    CMD python -c "import urllib.request; urllib.request.urlopen('http://localhost:8000/health')" || exit 1

# Labels for image metadata
LABEL maintainer="Phase IV Team" \
      version="1.0.0" \
      description="Phase IV Todo API - FastAPI Backend"

# Run the startup script (migrations + uvicorn)
CMD ["/app/start.sh"]
