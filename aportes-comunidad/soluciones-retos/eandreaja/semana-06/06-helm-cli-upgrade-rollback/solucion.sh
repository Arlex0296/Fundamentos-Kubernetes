#!/usr/bin/env bash
# Reto 06: secuencia de comandos de Helm que usé para resolverlo.
# Se ejecuta desde la carpeta semana-06 (la que contiene 06-helm-cli-upgrade-rollback/).
set -euo pipefail

CHART=./06-helm-cli-upgrade-rollback

# 1. Instalar la versión estable (revisión 1: nginx:alpine, 1 réplica).
helm install r6 "$CHART" --wait --timeout 120s

# 2. Simular el despliegue fallido (revisión 2). Como values-prod.yaml ya está corregido,
#    fuerzo aquí el tag roto original con --set para reproducir el fallo.
helm upgrade r6 "$CHART" -f "$CHART/values-prod.yaml" --set image.tag=version-fantasma-999
sleep 20
kubectl get pods -l app=reto-06-web

# 3. Auditar el historial: la revisión 2 aparece como deployed aunque su Pod no arranca.
helm history r6

# 4. Volver a la revisión 1. Helm crea la revisión 3 con el contenido de la 1.
helm rollback r6 1 --wait --timeout 120s
helm history r6

# 5. Desplegar producción con values-prod.yaml corregido (revisión 4: nginx:alpine, 2 réplicas).
helm upgrade r6 "$CHART" -f "$CHART/values-prod.yaml" --wait --timeout 120s
helm history r6
kubectl get pods -l app=reto-06-web
