#FROM dhi.io/nginx:1
#FROM nginx:1-alpine
FROM dhi.io/nginx:1.30-alpine3.23
# Minimum nginx version (<nginx>-r<alpine package release>): the base image must ship at least this (auto-updated by nginx-update.yml).
ARG NGINX_MIN_VERSION="1.30.9-r1"
RUN BASE="$NGINX_VERSION-r$PKG_RELEASE"; \
    [ "$(printf '%s\n' "$NGINX_MIN_VERSION" "$BASE" | sort -V | head -n1)" = "$NGINX_MIN_VERSION" ] \
    || { echo "nginx $BASE < $NGINX_MIN_VERSION" >&2; exit 1; }
#USER root
#RUN mkdir -p /etc/nginx/ssl
COPY nginx.conf /etc/nginx/nginx.conf
COPY selfsigned.crt /etc/nginx/ssl/selfsigned.crt
COPY selfsigned.key /etc/nginx/ssl/selfsigned.key
LABEL org.opencontainers.image.title="nginx-dhi" \
      org.opencontainers.image.description="Custom nginx image with ssl for wordpress"
USER nginx