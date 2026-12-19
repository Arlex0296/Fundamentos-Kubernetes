#!/usr/bin/env bash
# ✅ Reto 06: comandos que ejecuté para el upgrade fallido y el rollback

CHART=aportes-comunidad/soluciones-retos/parte193/semana-06/06-helm-cli-upgrade-rollback

# 1. Instalar la versión 1 (sana)
helm install r6 "$CHART"

# 2. Actualizar con los valores de producción (con la etiqueta rota, esto dejaba Pods en ImagePullBackOff)
helm upgrade r6 "$CHART" -f "$CHART/values-prod.yaml"

# 3. Auditar el historial de revisiones del release
helm history r6

# 4. Revertir a la revisión 1, la última que funcionaba
helm rollback r6 1
