# 📔 Bitácora Paso a Paso — Proyecto Final: KubeCafé Express

- **Participante:** `Cristian Guerra` (`@criguex`)
- **Sucursal:** `KubeCafé by criguex`
- **Fecha:** `2026-12-09`
- **Entorno:** Kind local (clúster `kubecafe`, 1 control-plane + 2 workers, Cilium), corrido en una máquina Windows con WSL2 dedicada a cargas pesadas (no en el portátil de trabajo diario).

---

## 🧭 Registro Paso a Paso por Misión

### Misión 1 · Tu Marca Real (`+10 XP`)
- **Comando ejecutado:** `./proyecto-final/scripts/preparar-mi-sucursal.sh criguex`
- **Resultado observado:** detectó mi perfil completo de `asistentes.json` (Senior SDET / QA Automation Engineer, ⚓ Capitán K8s, 400 XP) y las 7 semanas completadas (`semana-00` a `semana-06`). Generó `mi-sucursal.yaml` con `cafeName: "KubeCafé by criguex"`, `city: "Medellín"` y `signatureDrink: "Tinto Especial"` por defecto, que dejé tal cual por ser coherentes con mi perfil.
- **Archivos generados:** `mi-sucursal.yaml`, `argocd-application.yaml`, `README.md`, `bitacora.md`, `comunidad-bonus.json`, `evidencias/`.
- **Ajuste manual:** cambié `targetRevision: main` por `criguex/proyecto-final` en `argocd-application.yaml` porque trabajé en una rama propia (no directo en `main`) antes de abrir el PR.

### Misión 2 · Containerización y Pruebas Locales (`+25 XP`)
- **Comandos ejecutados:** `docker build` de las 3 imágenes, `docker run --entrypoint id`, `docker compose up -d`.
- **Validaciones realizadas:**
  - Las 3 imágenes corren como `uid=10001(appuser) gid=10001(appgroup)`, confirmado con `docker run --rm --entrypoint id` en cada una.
  - `curl http://localhost:8080/api/inspection` devolvió los 6 checks en `true` (`non_root`, `readonly_rootfs`, `no_sa_token`, `db_statefulset`, `secret_auth`, `active_baristas`).
  - `POST /api/internal/claim` sin cabecera interna devolvió `HTTP 403` (bloqueado por el proxy del Mostrador), tal como exige la guía.
  - Creé un pedido real (`Tinto Especial` para "Prueba war"): pasó de `en_cola` a `listo` y el log del Barista lo confirmó.
  - **Detalle real observado:** al arrancar, el Barista mostró varias líneas `Esperando a Caja: <urlopen error [Errno 111] Connection refused>` durante ~2-3 segundos — es la carrera normal de arranque (Caja aún no exponía el puerto); se resolvió solo sin reintentos manuales.

### Misión 3 · Harbor (Helm) + Kind + `StatefulSet` (`+40 XP`)
- **Comandos ejecutados:** `helm repo add harbor`, `helm upgrade --install harbor`, configuración de `harbor.local:30002` en `/etc/hosts` y `containerd` de los 3 nodos Kind, `docker push` de las 3 imágenes, `helm lint`, `helm upgrade --install kubecafe`, `helm test`.
- **Resultado observado:**
  - Harbor quedó con `harbor-core`, `harbor-portal` y `harbor-registry` `Available`. **Hallazgo real:** `harbor-jobservice` entró en `CrashLoopBackOff` al primer arranque; no bloqueó el push/pull de imágenes (que usan `harbor-registry`, no `jobservice`) y no afecta la Misión 3 ni la 5, pero queda anotado como desviación de la guía para quien lo revise.
  - **Problema real y su arreglo:** el `sed -i` de la guía oficial para editar `/etc/hosts` dentro de los nodos Kind falla con `Device or resource busy` (el `rename` interno de `sed -i` no funciona sobre ese punto de montaje). Lo resolví reescribiendo el archivo completo con Python (`open(p,'w').write(...)`, sin `rename`) en vez de `sed -i`. Con eso, los 3 nodos resolvieron `harbor.local` y `containerd` jaló las 3 imágenes sin ningún `ImagePullBackOff`.
  - `PVC` `pgdata-kubecafe-bodega-db-0` en `Bound` contra el `StorageClass standard` (default de Kind).
  - `helm test kubecafe -n kubecafe-express`: `Phase: Succeeded`.
  - Acceso verificado por `kubectl port-forward` (en este entorno, `NodePort` con la IP del nodo Kind no es alcanzable desde fuera de la red Docker del host, así que usé el túnel de `port-forward`, igual que indica el troubleshooting de la guía para macOS/Windows).

### Misión 4 · Pruebas de Fuego (`CKA / CKAD / CKS`) (`+55 XP`)
1. **Hora Pico (escalado `barista` `1 ➔ 3`):**
   - Creé 6 pedidos y escalé `barista` a 3 réplicas. Los 6 quedaron `listo`, repartidos entre los 3 pods (`...-47qc2`, `...-59cmt`, `...-jpj2m`) sin ningún ID duplicado ni perdido — `FOR UPDATE SKIP LOCKED` en PostgreSQL funcionó como se esperaba.
2. **Caos en la Bodega (`kubectl delete pod kubecafe-bodega-db-0`):**
   - Pedidos antes: 6. Borré el pod; el `StatefulSet` lo recreó con la misma identidad de red y reenganchó el mismo `PVC` en ~7 segundos. Pedidos después: 6. **Ningún pedido se perdió.**
3. **Zero Trust (`NetworkPolicy` hacia puerto `5432` y `/api/internal/`):**
   - Un Pod `intruso` (`busybox`) contra `kubecafe-bodega-db:5432` expiró por timeout (`nc: Connection timed out`) — bloqueado por `default-deny-all` + la regla que solo permite `caja → db`.
   - `POST /api/internal/claim` desde fuera del clúster devolvió `HTTP 403`.
4. **Pod Security Standards `restricted`:**
   - Apliqué las 3 labels (`enforce`/`audit`/`warn=restricted`) al namespace. `helm test` siguió en verde después (el chart ya cumplía `restricted` desde el diseño).
   - Un Pod `pod-inseguro` con `privileged: true` y `runAsUser: 0` fue **rechazado por el API Server** con el mensaje exacto esperado (`violates PodSecurity "restricted:latest": privileged ..., runAsUser=0 ...`).

### Misión 5 · GitOps con Argo CD (`+60 XP`)
- `helm uninstall kubecafe` antes de instalar Argo CD, para que lo adoptara limpio.
- Instalé Argo CD (`--server-side --force-conflicts`), expuse `argocd-server` por `NodePort` con `server.insecure: "true"`, apliqué el `AppProject` (`kubecafe-project`) y mi `Application` (`kubecafe-criguex`), apuntando a `criguex/Fundamentos-Kubernetes` rama `criguex/proyecto-final`.
- **Prueba A (Auto-Sync):** cambié `barista.replicaCount` de 1 a 3 en `mi-sucursal.yaml`, hice `git commit` + `git push` a mi Fork, forcé un refresh (`argocd.argoproj.io/refresh=hard`) y Argo CD escaló `kubecafe-barista` a 3 réplicas sin tocar `kubectl` ni `helm`.
- **Prueba B (Self-Heal):** borré manualmente `kubectl delete deployment kubecafe-mostrador`. Argo CD lo detectó y lo recreó solo, con los 2 pods `Ready` de nuevo en ~11 segundos.
- Estado final de la `Application`: `Synced` + `Healthy`.

### Misión 6 · Bitácora, Validador y PR (`+60 XP`)
- **Capturas guardadas en `evidencias/`:**
  - [x] `evidencias/sello-capitan-k8s.png` (Modo Certificado del Mostrador, los 6 checks del Sello de Inspección en verde)
  - [x] `evidencias/argocd-synced.png` (Application `kubecafe-criguex` en `Healthy` + `Synced`)
- **Caza de bugs en el validador (`verificar-proyecto-final.sh`):** encontré 4 falsos positivos reales corriendo mutantes contra el script real (no solo lectura de código); detalle completo en el repo público de QA `kubecafe-qa` (`qa/validador/proyecto-final/mutantes.sh` y `docs/validador/informe-proyecto-final.md`). En resumen: el validador solo revisa que `bitacora.md` exista (no su contenido), solo *avisa* (no falla) si faltan las capturas o las 4 respuestas de arquitectura siguen en `...`, y el chequeo de que `argocd-application.yaml` apunte a tu Fork usa coincidencia de subcadena en vez de comparar el dueño exacto del repo (un `repoURL` de un tercero cuyo nombre contenga tu usuario como subcadena también pasaría).
- **Validador (`./proyecto-final/scripts/verificar-proyecto-final.sh criguex`):** en verde, sin errores.

### Bonus Producción y Contribución (ruta a 1.000 XP)
- **HPA, ServiceMonitor y Gateway activados en `mi-sucursal.yaml`** (`hpa.enabled`, `monitoring.serviceMonitor.enabled`, `gateway.enabled`), desplegados por GitOps desde esta misma rama.
- **HPA en vivo (`evidencias/hpa-escalando.txt`):** con carga real, la CPU del barista pasó de 8 % a 608 % frente a un objetivo de 50 %, y `kubecafe-barista-hpa` subió de 1 a 4 réplicas (el máximo) en unos 30 s. Para que Argo CD no pelee con el HPA, la `Application` ignora `/spec/replicas` del barista.
- **ServiceMonitor (`evidencias/prometheus-target-up.txt`):** `kubecafe-caja-monitor` en `UP` en las 2 réplicas de la Caja, con `kubecafe_db_up = 1`.
- **Gateway (`evidencias/gateway-curl.txt`):** `gateway-lab` (Cilium, `PROGRAMMED=True`) responde `HTTP/1.1 200 OK` por envoy. Lo creé a mano en el clúster junto con el pool de IPs de Cilium; todavía no está en git.
- **Grafana (`evidencias/bonus-grafana-dashboard.png`):** dashboard propio con 5 paneles (base, baristas activos, pedidos por estado, réplicas del HPA y CPU del barista), desplegado por GitOps como `ConfigMap` en `observabilidad/`. Como cada réplica de la Caja reporta el total de la base, los paneles usan el máximo entre réplicas y no la suma. El hueco de 14:30 a 17:50 del 9-dic en las gráficas es real: WSL apagó el clúster.
- **Contribución:** el arreglo de los 4 falsos positivos del validador se fusionó en el curso (issue #223, PR #224).

---

## 🧠 Reflexión Técnica Final
1. **¿Qué fue lo más retador de integrar Docker, Helm, StatefulSet, NetworkPolicy y Argo CD?**
   - Lo más retador no fue ninguna pieza por separado, sino el orden de dependencias entre ellas en un clúster Kind de un solo host: Harbor necesita el `StorageClass` y el `NetworkPolicy` ya configurados, Argo CD necesita que las imágenes ya estén en Harbor (o cargadas con `kind load`) antes de aplicar la `Application`, y el `AppProject` tiene que existir antes que la `Application` o Argo CD la rechaza. Además, en un entorno con una VM que se reinicia entre sesiones (WSL), hay que repuntar Cilium a la IP real del control-plane cada vez que el runtime se reinicia, o el `NetworkPolicy` de Zero Trust simplemente no aplica.
2. **¿Qué aprendizaje te llevas para entornos reales de producción?**
   - Que un validador automático (CI, bot de un curso, gate de un pipeline) solo es tan bueno como sus pruebas negativas: aquí el script oficial "pasa" aunque falten las capturas obligatorias, aunque la bitácora esté vacía o aunque el `Application` de Argo CD apunte a un repo que no es el tuyo. En QA real eso se traduce directo a: cualquier chequeo de "existe el archivo" o "contiene la subcadena X" necesita también un chequeo de contenido y de identidad exacta, o el gate da una falsa sensación de seguridad.
