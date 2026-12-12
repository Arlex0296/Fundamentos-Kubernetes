FROM nginx:1.31-alpine

RUN apk update && apk upgrade --no-cache && rm -rf /var/cache/apk/* \
  && addgroup -g 10001 -S appgroup && adduser -u 10001 -S appuser -G appgroup

COPY nginx.conf /etc/nginx/nginx.conf.template
COPY index.html /usr/share/nginx/html/index.html

RUN chown -R 10001:10001 /usr/share/nginx/html /var/cache/nginx /var/log/nginx /etc/nginx

USER 10001:10001
EXPOSE 8080

HEALTHCHECK --interval=15s --timeout=3s --start-period=5s --retries=3 \
  CMD wget -qO- http://127.0.0.1:8080/ || exit 1

CMD ["sh", "-c", "export API_KEY=${API_KEY:-kubecafe-dev-key}; envsubst '${API_KEY}' < /etc/nginx/nginx.conf.template > /tmp/nginx.conf && exec nginx -g 'daemon off;' -c /tmp/nginx.conf"]
