FROM nginx:1.27-alpine

RUN addgroup -S -g 10014 appgroup && \
    adduser -S -D -h /home/appuser -G appgroup -u 10014 appuser && \
    printf '%s\n' \
      '#!/bin/sh' \
      'set -eu' \
      'ORIGIN="${BACKEND_ORIGIN:-http://127.0.0.1:80}"' \
      'ORIGIN="${ORIGIN%/}"' \
      'PORT="${PORT:-8080}"' \
      'cat > /tmp/nginx.conf <<CONF' \
      'worker_processes auto;' \
      'pid /tmp/nginx.pid;' \
      'error_log /dev/stderr warn;' \
      'events { worker_connections 1024; }' \
      'http {' \
      '  access_log off;' \
      '  client_body_temp_path /tmp/client_temp;' \
      '  proxy_temp_path /tmp/proxy_temp;' \
      '  fastcgi_temp_path /tmp/fastcgi_temp;' \
      '  uwsgi_temp_path /tmp/uwsgi_temp;' \
      '  scgi_temp_path /tmp/scgi_temp;' \
      '  map \$http_upgrade \$connection_upgrade { default upgrade; '\'''\'' close; }' \
      '  server {' \
      '    listen ${PORT};' \
      '    server_name _;' \
      '    location = /healthz { default_type text/plain; return 200 "ok\n"; }' \
      '    location / {' \
      '      proxy_pass ${ORIGIN};' \
      '      proxy_http_version 1.1;' \
      '      proxy_set_header Upgrade \$http_upgrade;' \
      '      proxy_set_header Connection \$connection_upgrade;' \
      '      proxy_set_header Host \$host;' \
      '      proxy_buffering off;' \
      '      proxy_request_buffering off;' \
      '      proxy_connect_timeout 15s;' \
      '      proxy_read_timeout 3600s;' \
      '      proxy_send_timeout 3600s;' \
      '    }' \
      '  }' \
      '}' \
      'CONF' \
      'exec nginx -c /tmp/nginx.conf -g "daemon off;"' \
      > /home/appuser/entrypoint.sh && \
    chmod 0755 /home/appuser/entrypoint.sh && \
    chown -R 10014:10014 /home/appuser

WORKDIR /home/appuser
EXPOSE 8080
USER 10014

ENTRYPOINT ["/home/appuser/entrypoint.sh"]
