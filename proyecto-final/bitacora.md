# 📔 Bitácora Paso a Paso — Proyecto Final: KubeCafé Express

Usa esta bitácora como plantilla para documentar tu progreso en cada una de las **6 Misiones** del Proyecto Final (**`+250 XP` totales**, de los cuales **`+50 XP`** corresponden a esta bitácora detallada).

- **Participante:** `<Tu Nombre>` (`@TU-USUARIO-GITHUB`)
- **Sucursal:** `KubeCafé by TU-USUARIO-GITHUB`
- **Fecha:** `YYYY-MM-DD`

---

## 🧭 Registro Paso a Paso por Misión

### Misión 1 · Tu Marca Real (`+10 XP`)
- **Comando ejecutado:** `./proyecto-final/scripts/preparar-mi-sucursal.sh TU-USUARIO-GITHUB`
- **Resultado observado:** *(¿Se detectó tu perfil de `asistentes.json` y tus semanas completadas?)*
- **Archivos generados:** `mi-sucursal.yaml`, `argocd-application.yaml`, `README.md`

### Misión 2 · Containerización y Pruebas Locales (`+25 XP`)
- **Comandos ejecutados:** `docker compose build` / `docker compose up -d`
- **Validaciones realizadas:**
  - Contenedores corriendo como usuario no-root (`UID 10001`): `...`
  - Respuesta de Mostrador (`http://localhost:8080`) y `/api/inspection`: `...`

### Misión 3 · Harbor Registry (Helm) + `StatefulSet` (`+40 XP`)
- **Comandos ejecutados:** `helm upgrade --install harbor ...`, `docker push harbor.local:30002/kubecafe/...`, `helm lint`, `helm upgrade --install`, `helm test`
- **Resultado observado:**
  - Imágenes publicadas en Harbor (`harbor.local:30002/kubecafe/`) y `containerd` configurado: `...`
  - `PVC` en estado `Bound` con `StorageClass`: `...`
  - `helm test kubecafe -n kubecafe-express`: `...`
  - Acceso por `NodePort` (`http://$NODE_IP:$MOSTRADOR_PORT`): `...`

### Misión 4 · Pruebas de Fuego (`CKA / CKAD / CKS`) (`+55 XP`)
1. **Hora Pico (escalado `barista` `1 ➔ 3`):**
   - *Observación:* `...`
2. **Caos en la Bodega (`kubectl delete pod kubecafe-bodega-db-0`):**
   - *¿Por qué no se perdieron los pedidos?* `...`
3. **Zero Trust (`NetworkPolicy` hacia puerto `5432`):**
   - *Resultado desde Pod intruso:* `...`

### Misión 5 · GitOps con Argo CD (`+60 XP`)
- **Exposición por `NodePort` (HTTP):** `http://$NODE_IP:$ARGO_PORT`
- **Prueba A (`Auto-Sync` desde tu Fork):** `...`
- **Prueba B (`Self-Heal` tras borrar `kubecafe-mostrador`):** `...`

### Bonus Observabilidad · Prometheus + Grafana (`+100 XP` Bonus Producción · Opcional)
- **Stack instalado:** `kube-prometheus-stack` vía Helm en namespace `monitoring` (`monitoring.serviceMonitor.enabled: true`)
- **Target `kubecafe-caja-monitor` en Prometheus (`UP`) y Dashboard en Grafana:** `...`

### Misión 6 · Bitácora, Validador y PR (`+60 XP` — `+50 XP` bitácora + `+10 XP` PR/evidencias)
- **Validador (`./proyecto-final/scripts/verificar-proyecto-final.sh TU-USUARIO-GITHUB`):** `...`
- **Capturas guardadas en `evidencias/`:**
  - [ ] `evidencias/sello-capitan-k8s.png`
  - [ ] `evidencias/argocd-synced.png`

---

## 🧠 Reflexión Técnica Final
1. **¿Qué fue lo más retador de integrar Docker, Helm, StatefulSet, NetworkPolicy y Argo CD?**
   - `...`
2. **¿Qué aprendizaje te llevas para entornos reales de producción?**
   - `...`
