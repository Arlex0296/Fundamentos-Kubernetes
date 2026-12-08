FROM python:3.15-alpine AS builder

WORKDIR /build
COPY requirements.txt .
RUN pip install --no-cache-dir --prefix=/install -r requirements.txt

FROM python:3.15-alpine AS runtime

ENV PYTHONDONTWRITEBYTECODE=1 \
  PYTHONUNBUFFERED=1

RUN apk update && apk upgrade --no-cache && rm -rf /var/cache/apk/* \
  && (python -m pip uninstall -y pip setuptools || true) \
  && rm -rf /usr/local/lib/python*/ensurepip \
  && addgroup -g 10001 -S appgroup && adduser -u 10001 -S appuser -G appgroup

COPY --from=builder /install /usr/local
WORKDIR /app
COPY app.py .

RUN chown -R 10001:10001 /app

USER 10001:10001
EXPOSE 8000

HEALTHCHECK --interval=15s --timeout=3s --start-period=5s --retries=3 \
  CMD wget -qO- http://127.0.0.1:8000/health || exit 1

CMD ["python", "app.py"]
