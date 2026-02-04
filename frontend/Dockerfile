# =============================================================================
# Phase IV Frontend Dockerfile
# Multi-stage build for Next.js 14 with standalone output
# =============================================================================

# =============================================================================
# Stage 1: Dependencies - Install npm packages
# =============================================================================
FROM node:20-alpine AS deps

WORKDIR /app

# Copy package files for dependency installation
COPY package.json package-lock.json* ./

# Install dependencies with clean install for reproducibility
RUN npm ci

# =============================================================================
# Stage 2: Builder - Build the Next.js application
# =============================================================================
FROM node:20-alpine AS builder

WORKDIR /app

# Copy dependencies from deps stage
COPY --from=deps /app/node_modules ./node_modules

# Copy source code and configuration files
COPY . .

# Set build-time environment variables
# NEXT_PUBLIC_ variables must be set at build time
ARG NEXT_PUBLIC_API_URL
ENV NEXT_PUBLIC_API_URL=${NEXT_PUBLIC_API_URL}

# Build the Next.js application
# This creates the .next/standalone directory when output: 'standalone' is set
RUN npm run build

# =============================================================================
# Stage 3: Production Runner - Minimal runtime image
# =============================================================================
FROM node:20-alpine AS runner

WORKDIR /app

# Set production environment
ENV NODE_ENV=production

# Create non-root user for security
RUN addgroup --system --gid 1001 nodejs && \
    adduser --system --uid 1001 nextjs

# Copy only the necessary files from the builder stage
# The standalone output includes the minimal server and dependencies
COPY --from=builder /app/.next/standalone ./
COPY --from=builder /app/.next/static ./.next/static

# Note: This project does not have a public folder
# If your project has a public folder, uncomment the following line:
# COPY --from=builder /app/public ./public

# Set correct ownership for the application directory
RUN chown -R nextjs:nodejs /app

# Switch to non-root user
USER nextjs

# Expose the application port
EXPOSE 3000

# Set environment variables for the Next.js server
ENV PORT=3000 \
    HOSTNAME="0.0.0.0"

# Labels for image metadata
LABEL maintainer="Phase IV Team" \
      version="1.0.0" \
      description="Phase IV Todo App - Next.js Frontend"

# Start the Next.js server
CMD ["node", "server.js"]
