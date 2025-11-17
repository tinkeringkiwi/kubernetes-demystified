# Simple Nginx image that serves the static index.html
# Build with: docker build -t your-username/kubernetes-demystified:latest .

FROM nginx:1.27-alpine

# Remove default Nginx static assets and copy our page
RUN rm -rf /usr/share/nginx/html/*
COPY index.html /usr/share/nginx/html/index.html

# Expose HTTP (the default Nginx listens on 80)
EXPOSE 80

# Healthcheck is optional; Kubernetes will do its own probes
# HEALTHCHECK CMD wget --spider -q http://localhost/ || exit 1

# Use the default Nginx startup command
