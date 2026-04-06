# Frontend - Simple nginx server
FROM node:18-alpine AS builder

WORKDIR /app

# Copy frontend files
COPY . .

# Frontend build (if needed for bundling)
# RUN npm install && npm run build

# Stage 2: Nginx
FROM nginx:alpine

# Copy nginx config
COPY nginx.conf /etc/nginx/nginx.conf

# Copy frontend files
COPY --from=builder /app /usr/share/nginx/html

EXPOSE 80

HEALTHCHECK --interval=30s --timeout=10s --start-period=10s --retries=3 \
    CMD wget --quiet --tries=1 --spider http://localhost/health.html || exit 1

CMD ["nginx", "-g", "daemon off;"]
