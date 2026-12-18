#!/usr/bin/env bash
# ⌨️ Completa aquí los comandos de Helm que ejecutaste para resolver el Reto 06:
# 1. Instalar v1 (helm install ...)
helm install r6 ./06-helm-cli-upgrade-rollback

# 2. Actualizar con values-prod.yaml (helm upgrade ...)
helm upgrade r6 ./06-helm-cli-upgrade-rollback -f ./06-helm-cli-upgrade-rollback/values-prod.yaml
kubectl get pods -l app=reto-06-web
# 3. Revisar historial (helm history ...)
 helm history r6
# 4. Revertir a revisión 1 (helm rollback ...)
helm rollback r6 1