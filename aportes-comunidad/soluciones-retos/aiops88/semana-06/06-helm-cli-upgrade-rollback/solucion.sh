#!/usr/bin/env bash
# Reto 06: ciclo de vida de un release con Helm CLI.
# Se ejecuta desde aportes-comunidad/soluciones-retos/aiops88/semana-06/06-helm-cli-upgrade-rollback

# 1. Instalar v1 (nginx:alpine, 1 réplica) -> revisión 1
helm install r6 .

# 2. Actualizar con values-prod.yaml (tag version-fantasma-999, 2 réplicas) -> revisión 2.
#    --wait --timeout hace que el upgrade falle si los Pods no quedan listos (ImagePullBackOff).
helm upgrade r6 . -f values-prod.yaml --wait --timeout 60s

# 3. Revisar historial: revisión 1 deployed/superseded, revisión 2 failed
helm history r6

# 4. Revertir a la revisión 1 -> crea la revisión 3 con la configuración de la 1
helm rollback r6 1
helm history r6

# 5. Con values-prod.yaml corregido (tag: alpine), el upgrade queda sano
helm upgrade r6 . -f values-prod.yaml --wait --timeout 60s
