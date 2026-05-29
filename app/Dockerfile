FROM node:22-alpine AS builder

WORKDIR /app
COPY package.json package-lock.json ./
RUN npm ci
COPY . .
RUN npm run build

FROM nginxinc/nginx-unprivileged:1.25-alpine AS runtime

COPY nginx.conf /etc/nginx/conf.d/default.conf

COPY --from=builder --chown=nginx:nginx /app/dist /app/html

EXPOSE 8080

# Forzamos IPv4 (127.0.0.1) para saltar el fallo de resolución IPv6 del entorno inmutable
HEALTHCHECK --interval=10s --timeout=3s --start-period=5s --retries=2 \
  CMD wget --quiet --tries=1 --spider http://127.0.0.1:8080/health || exit 1

CMD ["nginx", "-g", "daemon off;"]
