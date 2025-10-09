# Multi-stage Dockerfile for LiveKit Voice Agent
FROM node:18-alpine AS frontend-builder

# Set working directory
WORKDIR /app/frontend

# Copy package files first
COPY agent-starter-react/package*.json ./
COPY agent-starter-react/pnpm-lock.yaml ./

# Install dependencies
RUN npm install -g pnpm && pnpm install

# Copy source code (excluding node_modules and .next)
COPY agent-starter-react/app ./app
COPY agent-starter-react/components ./components
COPY agent-starter-react/hooks ./hooks
COPY agent-starter-react/lib ./lib
COPY agent-starter-react/public ./public
COPY agent-starter-react/*.ts ./
COPY agent-starter-react/*.js ./
COPY agent-starter-react/*.json ./
COPY agent-starter-react/*.mjs ./

# Build the application for production
RUN pnpm run build

# Python backend stage
FROM python:3.11-slim

# Set working directory
WORKDIR /app

# Install system dependencies
RUN apt-get update && apt-get install -y \
    gcc \
    g++ \
    portaudio19-dev \
    curl \
    && rm -rf /var/lib/apt/lists/*

# Copy requirements and install Python dependencies
COPY requirements.txt .
RUN pip install --no-cache-dir -r requirements.txt

# Copy backend source code
COPY server.py .

# Copy built Next.js frontend from previous stage
COPY --from=frontend-builder /app/frontend/.next ./static/.next
COPY --from=frontend-builder /app/frontend/public ./static/public
COPY --from=frontend-builder /app/frontend/package.json ./static/
COPY --from=frontend-builder /app/frontend/next.config.ts ./static/
COPY --from=frontend-builder /app/frontend/node_modules ./static/node_modules

# Create non-root user
RUN useradd -m -u 1000 appuser && chown -R appuser:appuser /app
USER appuser

# Expose port
EXPOSE 8080

# Start the application
CMD ["python", "server.py", "dev"]

