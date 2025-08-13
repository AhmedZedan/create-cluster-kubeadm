# Stage 1: Build stage - Install the module and its dependencies
FROM postman/newman:5.3-alpine AS builder

# Install the module globally
RUN npm install -g newman-reporter-csvallinone && \
    npm cache clean --force


FROM postman/newman:5.3-alpine

# USER root

# Update/upgrade, install extras, install reporter, clean caches
RUN apk update; \
    apk upgrade; \
    apk add --no-cache curl zip iputils; \
    rm -rf /var/cache/apk/*

# Desired DNS template
RUN printf "nameserver 8.8.8.8\nnameserver 1.1.1.1\n" > /usr/local/share/resolv.conf.dns

# Minimal entrypoint: try to set DNS, then exec newman
RUN cat > /usr/local/bin/docker-entrypoint.sh <<'EOF' && chmod +x /usr/local/bin/docker-entrypoint.sh
#!/bin/sh
set -e

# Try to write DNS config in-place (works with bind-mounted /etc/resolv.conf)
if ! cat /usr/local/share/resolv.conf.dns > /etc/resolv.conf 2>/dev/null; then
  echo "Warning: could not write /etc/resolv.conf (possibly read-only). Consider --dns=8.8.8.8 --dns=1.1.1.1" >&2
fi

cat /etc/resolv.conf

# If no args, or first arg is a flag, run newman by default
if [ "$#" -eq 0 ] || [ "${1#-}" != "$1" ]; then
  set -- newman "$@"
fi

# Hand off to the requested command
exec "$@"
EOF

# Copy only the necessary node modules from the builder stage
COPY --from=builder /usr/local/lib/node_modules/newman-reporter-csvallinone /usr/local/lib/node_modules/newman-reporter-csvallinone

ENV NODE_PATH=/usr/local/lib/node_modules

WORKDIR /etc/newman

ENTRYPOINT ["/usr/local/bin/docker-entrypoint.sh"]

# CMD ["tail", "-f", "/dev/null"]
