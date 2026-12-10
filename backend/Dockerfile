# ==============================================================================
# PlayNepal Backend API Dockerfile (Production-Ready)
# ==============================================================================
FROM node:20-alpine AS base

# Install curl/wget for healthchecks and dumb-init for proper PID 1 signal forwarding
RUN apk add --no-cache dumb-init curl wget

WORKDIR /app

# Ensure production environment
ENV NODE_ENV=production
ENV PORT=5000

# Install production dependencies first (layer caching)
COPY package*.json ./
RUN npm ci --omit=dev --ignore-scripts && npm cache clean --force

# Copy application source code
COPY . .

# Create uploads directory and grant ownership to non-root user
RUN mkdir -p uploads && chown -R node:node /app

# Switch to non-root user
USER node

# Expose backend API port
EXPOSE 5000

# Container healthcheck testing the /health status endpoint
HEALTHCHECK --interval=30s --timeout=5s --start-period=10s --retries=3 \
  CMD sh -c "wget -qO- http://127.0.0.1:${PORT:-5000}/health > /dev/null || exit 1"

# dumb-init forwards SIGTERM/SIGINT signals cleanly to node
ENTRYPOINT ["/usr/bin/dumb-init", "--"]
CMD ["node", "server.js"]
