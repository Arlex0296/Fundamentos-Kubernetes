# 📔 Bitácora de Navegación — Semana 01

## 🧭 Resumen de la Semana
* **Tripulante:** `@aiops88`
* **Módulo:** `Semana 01 — 🌱 Arquitectura de Kubernetes y Pods`
* **Fecha:** `2026-12-06`
* **Resultado:** 4/4 retos resueltos y validados ([PR #210](https://github.com/edwinbermudez91/Fundamentos-Kubernetes/pull/210)), más tres fallas de entorno diagnosticadas en el clúster local (DNS del nodo, importación de imágenes multi-arquitectura y reserva de puertos en Windows).

---

## 1️⃣ 🧩 Diagnóstico y resolución

El criterio de diagnóstico de la semana fue ubicar **qué componente rechaza el Pod**. Cada componente valida solo su responsabilidad, por lo que las fallas aparecen en capas y la columna `From` de los eventos identifica quién reportó cada una:

```
kubectl apply
    │
    ▼
① API Server ── ¿el manifiesto es válido? (tipo, esquema, rangos) ──► rechazo inmediato
    │ (persistido en etcd)
    ▼
② Scheduler ─── ¿qué nodo tiene capacidad para los requests?     ──► Pending
    │
    ▼
③ Kubelet ───── descarga la imagen y arranca el contenedor        ──► ErrImagePull / CrashLoopBackOff
```

| Reto | Estado observado | Componente | Causa raíz | Corrección aplicada |
| :---: | :--- | :--- | :--- | :--- |
| 01 | Rechazo en `apply`, luego `ErrImagePull` | API Server → Kubelet | `containerPort: 80809` fuera de rango; tag `version-fantasma-999` inexistente | `containerPort: 80`, `nginx:1.27-alpine` |
| 02 | `CrashLoopBackOff`, `RESTARTS` en aumento | Kubelet (runtime) | `echho` inexistente: `Exit Code 127` | `echo` |
| 03 | `Pending`, sin nodo asignado | Scheduler | `requests` de 64 CPU y 500Gi contra un `Allocatable` de 14 CPU y ~7.5Gi | `cpu: 100m`, `memory: 16Mi` |
| 04 | Rechazo en `apply` | API Server | `apiVersion: v2` inexistente; campos `imaeg` y `port` | `apiVersion: v1`, `image`, `containerPort` |

**Reto 01 — fallas en capas.** El API Server rechazó el manifiesto antes de persistirlo (*fail-fast*): un puerto es un entero de 16 bits (1–65535). Corregido el puerto, el Scheduler asignó el nodo sin evaluar la imagen y la falla apareció recién en el Kubelet. `ErrImagePull` y `ImagePullBackOff` alternan porque el Kubelet reintenta con *backoff* exponencial, sin poder distinguir entre un tag inexistente y una indisponibilidad temporal del registry. Se eligió una versión fija en lugar de `latest` para que el despliegue sea reproducible.

**Reto 02 — `describe` y `logs` son vistas complementarias.** `kubectl describe` mostró el estado desde Kubernetes (`Last State: Terminated`, `Exit Code: 127`) y `kubectl logs` la salida del proceso (`echho: not found`). El operador `&&` cortó la cadena antes del `sleep`, lo que hizo visible la falla; con `;` el contenedor habría quedado `Running` ocultando el error. Ante reinicios, `kubectl logs --previous` recupera la salida del contenedor anterior. Con `restartPolicy: Always` (valor por defecto) el Kubelet reinicia el contenedor incluso cuando termina con código 0; las tareas finitas corresponden a un `Job`.

**Reto 03 — los `requests` son reservas, no consumo.** El evento `FailedScheduling` (`0/1 nodes are available: Insufficient cpu, Insufficient memory`) indicó que ningún nodo cubría la reserva, y `preemption: not helpful` que ni desalojando Pods de menor prioridad habría capacidad. El Scheduler compara la suma de `requests` contra el `Allocatable` del nodo, no contra el uso real. Durante la corrección, un intercambio de valores (`cpu: "16Mi"`, `memory: "100m"`) fue aceptado por el API Server porque ambos son cantidades válidas; el cambio en el mensaje del evento (solo `Insufficient cpu`) permitió detectarlo.

**Reto 04 — validación por fases.** El API Server resuelve primero el tipo (`apiVersion` + `kind`): sin un tipo conocido detiene el análisis (`no matches for kind "Pod" in version "v2"`). Después, la decodificación estricta reporta todos los campos desconocidos juntos (`unknown field "spec.containers[0].imaeg"`). La ruta del error sin índices es la entrada para `kubectl explain pod.spec.containers.ports`, y `kubectl api-resources` confirma la versión de cada tipo. Los nombres de campo distinguen mayúsculas (`containerPort`).

### Fallas de entorno fuera del alcance de los enunciados
- **DNS del nodo (kind sobre Docker Desktop):** con la imagen ya corregida, el Pod seguía en `ErrImagePull`, pero el mensaje cambió a `lookup auth.docker.io on 192.168.65.254:53: server misbehaving`. La comparación entre `docker pull` desde el host (exitoso) y `getent hosts auth.docker.io` desde el nodo (sin respuesta) aisló la falla en el resolver de la red `kind`. Se corrigió apuntando el `/etc/resolv.conf` del nodo a resolvers públicos. El estado de un Pod indica la categoría de la falla; la causa está en el mensaje del evento.
- **Imágenes multi-arquitectura:** `kind load docker-image` falló con `content digest ... not found` porque la imagen es un índice multi-arquitectura del que solo estaba descargada la variante `linux/amd64` (verificado con `docker image ls --tree`). Se descartó el atajo y se corrigió la causa raíz (DNS).
- **Reserva de puertos en Windows:** tras un reinicio, WinNAT reservó un rango que incluía el puerto publicado del API Server de kind; el nodo quedó `Up` sin puerto publicado y `kubectl` sin conexión. Se diagnosticó con `netsh interface ipv4 show excludedportrange protocol=tcp`.

---

## 2️⃣ 💻 Comandos y herramientas utilizados

```bash
# Ciclo de vida del Pod
kubectl apply -f <manifiesto>
kubectl get pods -w                         # cambios de estado en vivo
kubectl get pod <pod> -o wide               # nodo e IP asignados
kubectl delete pod <pod>                    # image, command y resources son inmutables en un Pod

# Diagnóstico por componente
kubectl describe pod <pod>                  # Events (columna From) y Last State / Exit Code
kubectl logs <pod> [--previous]             # salida del proceso, actual o del contenedor anterior
kubectl get events --field-selector involvedObject.name=<pod>
kubectl describe node <nodo>                # Capacity, Allocatable, Allocated resources

# Esquema de la API
kubectl api-resources                       # tipos disponibles y su apiVersion
kubectl explain pod.spec.containers.ports   # campos válidos y obligatorios

# Diagnóstico del nodo de kind
docker exec <nodo> getent hosts <dominio>   # resolución DNS desde el nodo
docker image ls --tree <imagen>             # variantes por arquitectura
netsh interface ipv4 show excludedportrange protocol=tcp
```

---

## 3️⃣ 🚀 Aplicación en Kubernetes y producción

- **Triage por componente:** antes de modificar un manifiesto, identificar quién rechaza el Pod. Rechazo en `apply` → API Server; `Pending` → Scheduler (capacidad, *taints*, afinidad); `ErrImagePull` o `CrashLoopBackOff` → Kubelet, registry o aplicación.
- **Validación antes del despliegue:** `kubectl apply --dry-run=server` y `kubectl diff` detectan en el pipeline los errores de esquema que este módulo encontró en el clúster.
- **Imágenes:** tags versionados (o *digest*) en lugar de `latest`, y builds multi-arquitectura cuando los nodos son heterogéneos (amd64/arm64).
- **Recursos:** `requests` dimensionados según consumo medido y `limits` de memoria para acotar el impacto de una fuga (`OOMKilled`, `Exit Code 137`). Un `Pending` persistente es la señal que utiliza el *cluster autoscaler* para aprovisionar nodos.
- **Cargas finitas:** `Job` con `restartPolicy: OnFailure` o `Never`; los Pods sueltos no se recrean ante fallas de nodo, para eso existen los Deployments (semana 02).

---

<div align="center">
  <sub>☕ Parte de mi Portafolio Profesional de Aprendizaje en <b><a href="https://github.com/edwinbermudez91/Fundamentos-Kubernetes">De Cero a Capitán en Kubernetes — Cloud Native Medellín (CNCF)</a></b></sub>
</div>
