# 🧪 Ejemplos Prácticos de la Semana 05: Operación, Límites y Seguridad

¡Bienvenido a los laboratorios de la **Semana 05**!  
Esta guía está pensada paso a paso para principiantes, explicando **qué es cada campo de los manifiestos YAML**, **qué hace cada comando** y **qué respuesta debes esperar en tu terminal**.

Todos los comandos se ejecutan desde la raíz del repositorio (`Fundamentos-Kubernetes`):

```bash
cd Fundamentos-Kubernetes
git pull origin main
```

![Diagrama Semana 05: Operación, Límites y Seguridad](./diagrama-semana05.svg)

---

## 📑 Índice de Laboratorios

| Archivo | Concepto Clave | Equivalente en ☕ KubeCafé |
| :--- | :--- | :--- |
| [`01-probes-salud-startup-liveness-readiness.yaml`](./01-probes-salud-startup-liveness-readiness.yaml) | `Startup`, `Readiness` y `Liveness` Probes | Termómetros que verifican si la cafetera ya calentó y si sigue viva. |
| [`02-recursos-limits-oomkilled.yaml`](./02-recursos-limits-oomkilled.yaml) | `requests`, `limits` y `OOMKilled` (`137`) | Tope máximo de agua/energía por mesa para no tumbar el local. |
| [`03-namespace-resourcequota-limitrange.yaml`](./03-namespace-resourcequota-limitrange.yaml) | `Namespace`, `ResourceQuota` y `LimitRange` | Presupuesto total asignado a una sucursal de KubeCafé. |
| [`04-security-context-nonroot.yaml`](./04-security-context-nonroot.yaml) | `SecurityContext` no-root y rootfs `readOnly` | Barista trabajando con equipo de protección y sin llaves maestras. |
| [`05a`](./05a-serviceaccount.yaml)–[`05c`](./05c-rolebinding.yaml) | `ServiceAccount`, `Role` y `RoleBinding` | Carnet de empleado con permiso solo para consultar pedidos, no borrarlos. |
| [`06a`](./06a-pods-y-servicio.yaml)–[`06d`](./06d-ns-externo-y-politica.yaml) | `NetworkPolicy` (Pod-a-Pod, *Default Deny* y Namespaces) | Puerta de acceso a la caja fuerte: solo entra el Backend o Namespace autorizado. |

---

## 📊 Preparación (Antes de los Ejercicios): ¿Cómo ver las métricas? — ¿Cuál escoger?

En el **Lab 2** veremos cómo un contenedor consume memoria hasta morir por `OOMKilled`. Antes de empezar, elige **una** de estas 3 opciones según los recursos de tu equipo:

| Opción | Qué instala | ¿Guarda historial tras `OOMKilled`? | ¿Cuál escoger? |
| :--- | :--- | :---: | :--- |
| **A · Logs `cgroup` + [Headlamp](../../semana-01-arquitectura/headlamp.md)** | **Nada** *(0 RAM extra)* | En logs en vivo | Si tu clúster tiene poca RAM o quieres ir directo sin instalar nada ([ver guía paso a paso de Headlamp](../../semana-01-arquitectura/headlamp.md)). |
| **B · `metrics-server`** | Solo API de `kubectl top` | **No** *(solo estado vivo cada 15–60s)* | Si solo quieres habilitar `kubectl top pods` y gráficas básicas en Headlamp. |
| **C · Prometheus + Grafana (NodePort)** | Stack completo en `monitoring` | **Sí** *(curva completa en Grafana)* | **Recomendado si quieres ver la gráfica real** antes/después del `OOMKilled` *(conecta con el Lab 09 de `Blindando-Kubernetes`)*. |

### Paso a paso para la Opción A (Logs en vivo + Headlamp)
1. Si aún no tienes **Headlamp** abierto, sigue la [**Guía paso a paso de Headlamp**](../../semana-01-arquitectura/headlamp.md) (Desktop o Helm en el clúster).
2. En el **Lab 2** simplemente aplica el Pod y observa la RAM en vivo desde su salida estándar (`kubectl logs -f -l app=oom-demo`) y los eventos en Headlamp (**Workloads ➔ Pods ➔ Events**).

### Paso a paso para dejar lista la Opción B (`metrics-server` para `kubectl top` y Headlamp)
```bash
# Paso 1: Instalar el manifiesto oficial de metrics-server
kubectl apply -f https://github.com/kubernetes-sigs/metrics-server/releases/latest/download/components.yaml

# Paso 2 (Kind / Docker Desktop / Minikube): permitir certificados autofirmados del kubelet
kubectl patch deployment metrics-server -n kube-system --type='json' \
  -p='[{"op": "add", "path": "/spec/template/spec/containers/0/args/-", "value": "--kubelet-insecure-tls"}]'

# Paso 3: Esperar a que esté disponible y comprobar métricas
kubectl wait --for=condition=Available deployment/metrics-server -n kube-system --timeout=90s
kubectl top nodes
kubectl top pods -A
```
> 💡 **Nota:** Si usaste el script automático `setup-lab.sh` de la Semana 01, `metrics-server` y **Headlamp** ya vienen instalados por defecto.

### Paso a paso para dejar lista la Opción C (Prometheus + Grafana por NodePort `30300`)
```bash
# Paso 1: Agregar el repositorio oficial de Prometheus
helm repo add prometheus-community https://prometheus-community.github.io/helm-charts
helm repo update

# Paso 2: Instalar Prometheus + Grafana expuesto por NodePort (sin Alertmanager para ahorrar RAM)
helm upgrade --install kube-prometheus prometheus-community/kube-prometheus-stack \
  --namespace monitoring --create-namespace \
  --set grafana.adminPassword=prom-operator \
  --set grafana.service.type=NodePort \
  --set grafana.service.nodePort=30300 \
  --set alertmanager.enabled=false

# Paso 3: Esperar a que Grafana esté listo y obtener la URL de acceso
kubectl wait --for=condition=Available deployment/kube-prometheus-grafana -n monitoring --timeout=5m
export NODE_IP=$(kubectl get nodes -o jsonpath='{.items[0].status.addresses[?(@.type=="InternalIP")].address}')
echo "📊 Grafana: http://$NODE_IP:30300  (usuario: admin | pass: prom-operator)"
```
> 💡 **¿Usas Kind en macOS/Windows?** Si `$NODE_IP` (`172.18.0.x`) no abre directo en tu navegador, usa: `kubectl port-forward -n monitoring svc/kube-prometheus-grafana 3000:80` y entra a `http://localhost:3000`.
>
> 📈 **Dónde ver tus Pods en Grafana:** abre **Dashboards ➔ Kubernetes / Compute Resources / Pod** (filtra por `default` / `oom-demo`), o en **Explore ➔ Prometheus** usa:
> ```promql
> container_memory_working_set_bytes{pod=~"oom-demo.*", container="stress-mem"} / 1024 / 1024
> ```

---

## 🌡️ Lab 1: Sondas de Salud (`Startup`, `Readiness` y `Liveness`)

### 🧩 ¿Qué es cada ítem en `01-probes-salud-startup-liveness-readiness.yaml`?
- **`startupProbe` (`exec: cat /tmp/ready`):** protege aplicaciones lentas al arrancar. Mientras no pase, Kubernetes **no ejecuta** ni `readinessProbe` ni `livenessProbe`. Aquí intenta hasta `failureThreshold: 10` veces cada `periodSeconds: 2` (`20s` máximo).
- **`readinessProbe` (`exec: cat /tmp/ready`):** decide si el Pod puede recibir tráfico del `Service`. Si falla `2` veces seguidas (`periodSeconds: 4`), Kubernetes **quita su IP del `EndpointSlice`** sin reiniciar el contenedor *(nota: `EndpointSlice` de `discovery.k8s.io/v1` reemplaza al antiguo `Endpoints`, deprecado desde Kubernetes v1.33+)*.
- **`livenessProbe` (`httpGet / :80`):** vigila si el proceso sigue sano por HTTP. Si falla `3` veces seguidas (`periodSeconds: 5`), Kubernetes **mata y reinicia** el contenedor.
- **`cafetera-probes-svc` (`ClusterIP`):** el `Service` que balancea tráfico hacia los Pods con etiqueta `app=cafetera-probes` que estén en estado `Ready`.

### Paso 1: Despliega la cafetera con sondas y verifica `EndpointSlice`
```bash
# 1. Crea el Deployment y el Service
kubectl apply -f semana-05-operacion-seguridad/1.ejemplos/01-probes-salud-startup-liveness-readiness.yaml

# 2. Espera a que startupProbe y readinessProbe marquen el Pod como Ready (1/1)
kubectl wait --for=condition=ready pod -l app=cafetera-probes --timeout=90s

# 3. Compara la IP del Pod con la IP registrada en el EndpointSlice del Service
kubectl get pods -l app=cafetera-probes -o wide
kubectl get endpointslices -l kubernetes.io/service-name=cafetera-probes-svc
kubectl describe endpointslices.discovery.k8s.io -l kubernetes.io/service-name=cafetera-probes-svc

# 4. Inspecciona la configuración de las tres sondas en el Pod
kubectl describe pod -l app=cafetera-probes | grep -E "Startup|Liveness|Readiness"
```
> 💡 **Respuesta esperada:** la IP de `kubectl get pods -o wide` coincide con la que aparece en `ENDPOINTS` y en `Addresses:` del `EndpointSlice`, con **`Conditions: Ready: true, Serving: true`**.

> 🔄 **(Recomendado) Abre otra terminal y deja tráfico `curl` continuo** para ver en vivo cuándo el `Service` deja de responder y cuándo se recupera en los Pasos 2 y 3:
> ```bash
> kubectl run cliente-curl --rm -i --tty --restart=Never --image=curlimages/curl -- \
>   sh -c 'while true; do curl -s -o /dev/null -w "HTTP %{http_code}\n" --max-time 2 http://cafetera-probes-svc || echo "SIN SERVICIO (sin endpoints Ready)"; sleep 1; done'
> ```

### Paso 2: Simula un fallo de `Readiness` (sin reiniciar el Pod)
```bash
# 1. Borramos /tmp/ready dentro del contenedor -> falla readinessProbe
kubectl exec deployment/cafetera-probes -- rm -f /tmp/ready

# 2. Esperamos ~8 segundos (periodSeconds: 4 × failureThreshold: 2)
sleep 8
kubectl get pods -l app=cafetera-probes -o wide
kubectl get endpointslices -l kubernetes.io/service-name=cafetera-probes-svc
kubectl describe endpointslices.discovery.k8s.io -l kubernetes.io/service-name=cafetera-probes-svc
```
> 💡 **Respuesta esperada y detalle clave de `EndpointSlice`:**
> - El Pod pasa a **`0/1 Running`** (con **`RESTARTS: 0`**, no se reinició).
> - **¿Por qué sigue apareciendo la IP en `kubectl get endpointslices`?** A diferencia del antiguo `Endpoints` (donde la IP desaparecía), en **`EndpointSlice`** la IP del Pod **sigue listada** en `ENDPOINTS`, pero al ejecutar `kubectl describe endpointslices.discovery.k8s.io -l kubernetes.io/service-name=cafetera-probes-svc` verás **`Conditions: Ready: false, Serving: false`**. Con `Ready: false`, `kube-proxy`/CNI dejan de enviar tráfico a esa IP.
> - ⚠️ **¿Por qué se quedó sin servicio?** Porque el Deployment tiene `replicas: 1` y `readinessProbe` **no reinicia** el Pod (en producción debes tener `replicas >= 2` para que otro Pod con `Ready: true` siga respondiendo).
>
> **Para recuperarlo manualmente** vuelve a crear el archivo:
> ```bash
> kubectl exec deployment/cafetera-probes -- touch /tmp/ready
> kubectl get pods -l app=cafetera-probes
> ```

### Paso 3: Simula un fallo de `Liveness` (auto-reparación con reinicio)
A diferencia de `Readiness`, si la app deja de responder correctamente en HTTP (`/`), **`livenessProbe` reinicia el contenedor automáticamente** después de `failureThreshold: 3` intentos (`~15s`):

```bash
# 1. Hacemos que Nginx devuelva HTTP 404/403 en "/" mientras sigue corriendo
kubectl exec deployment/cafetera-probes -- rm -f /usr/share/nginx/html/index.html

# 2. Espera ~20 segundos y observa cómo Kubernetes lo reinicia (RESTARTS: 1)
sleep 20
kubectl get pods -l app=cafetera-probes -o wide
kubectl describe pod -l app=cafetera-probes | tail -n 10
kubectl describe endpointslices.discovery.k8s.io -l kubernetes.io/service-name=cafetera-probes-svc
```
> 💡 **Respuesta esperada:**
> - Verás el evento `Unhealthy: Liveness probe failed: HTTP probe failed with statuscode: 404` y `Killing container web`.
> - El Pod se reinicia solo (`RESTARTS: 1`), recupera `/usr/share/nginx/html/index.html` y `/tmp/ready`, y vuelve a **`1/1 Running`** con **`Ready: true`** en el `EndpointSlice` de `cafetera-probes-svc`.

---

## ⚡ Lab 2: `requests`, `limits` y Simulación de `OOMKilled` (`Exit Code 137`)

### 🧩 ¿Qué es cada ítem en `02-recursos-limits-oomkilled.yaml`?
- **`resources.requests` (`cpu: "50m"`, `memory: "16Mi"`):** cantidad **mínima garantizada** que el *Scheduler* reserva en el nodo para poder agendar el Pod (`50m` = 5% de 1 vCPU).
- **`resources.limits` (`cpu: "200m"`, `memory: "32Mi"`):** **techo máximo** permitido. Si supera CPU, el kernel lo frena (*CPU throttling*); si supera la memoria RAM (`32Mi`), el kernel Linux lo mata inmediatamente.
- **Script `stress-mem`:** lee el consumo real de RAM desde el `cgroup` del contenedor (`/sys/fs/cgroup/memory.current`) e imprime la subida cada `3s` (`+2 MiB`) hasta rebasar `32Mi`, provocando **`OOMKilled`** (`Exit Code 137` = señal `SIGKILL` `128 + 9`).

### Paso 1: Despliega el Pod y mira subir la RAM real en vivo (sin `metrics-server`)
```bash
# 1. Aplica el Deployment oom-demo
kubectl apply -f semana-05-operacion-seguridad/1.ejemplos/02-recursos-limits-oomkilled.yaml

# 2. En esta terminal sigue los logs en vivo (también visibles en Headlamp -> Pod -> Logs)
kubectl logs -f deployment/oom-demo
```
*(En otra terminal puedes observar el estado del Pod con `kubectl get pods -l app=oom-demo -w` y presionar `Ctrl+C` al ver `OOMKilled` / `CrashLoopBackOff`).*

> 💡 **Comportamiento esperado en los Logs (`kubectl logs`):**
> Verás crecer la memoria cada `3s` en bloques de `+2 MiB` (`Inicio | RAM cgroup: ~7 MiB / 32 MiB` → `Paso 1`, `Paso 2`...) hasta acercarse a **`32 MiB`**, momento en que el kernel Linux mata el proceso de golpe y la terminal se corta (`OOMKilled`).

### Paso 2: Inspecciona el motivo exacto y compáralo con Grafana
```bash
kubectl describe pod -l app=oom-demo | grep -A 8 "Last State"
```
> 💡 **Respuesta esperada en `kubectl describe`:**
> ```text
>     Last State:     Terminated
>       Reason:       OOMKilled
>       Exit Code:    137
> ```
>
> 📊 **Comportamiento esperado si usas Grafana (Opción C):**
> - **Línea naranja (`limits: 32 MiB`) y línea roja (`requests: 16 MiB`):** muestran el techo duro (`32 MiB`) y la memoria garantizada (`16 MiB`).
> - **Línea verde (`stress-mem`) en "diente de sierra":** cada subida seguida de una caída brusca a `~3–4 MiB` corresponde a un ciclo de **`OOMKilled` + reinicio** (`CrashLoopBackOff`).
> - **¿Por qué el pico verde suele verse debajo de `32 MiB` (ej. ~9–25 MiB)?** Porque Prometheus muestrea (*scrape interval*) cada `15–30s`. Como el script suma `+2 MiB` cada `3s` y muere al instante al tocar `32 MiB`, la muestra suele caer en plena subida y en la siguiente foto el contenedor ya reinició. Por eso `kubectl logs` (cada `3s`) muestra el techo real y Grafana muestra el patrón histórico de reinicios.
> - **`CPU Usage` y `CPU Throttling`:** verás el consumo de CPU casi en `0` (`requests: 50m`, `limits: 200m`) y **`CPU Throttling: 0%`**, porque el script solo duerme (`time.sleep`) y reserva RAM; recuerda que falta de CPU produce *throttling* (lentitud), mientras que exceso de RAM produce **`OOMKilled`** (muerte inmediata).

### Paso 3: ¿Cómo solucionarlo para estabilizar el Pod?
El script `stress-mem` llega hasta `~40 MiB` (`~7–10 MiB` de Python + `15 × 2 MiB` = `30 MiB`) y luego duerme estable (`time.sleep(3600)`). Por eso `32Mi` no le alcanza, pero subir el límite a **`64Mi`** (y `requests` a `32Mi`) lo estabiliza por completo:

```bash
# 1. Ajusta requests (32Mi) y limits (64Mi) en el Deployment sin editar el YAML
kubectl set resources deployment/oom-demo --requests=cpu=50m,memory=32Mi --limits=cpu=200m,memory=64Mi

# 2. Espera a que el nuevo Pod quede listo y verifica que ya no reinicia
kubectl rollout status deployment/oom-demo
kubectl get pods -l app=oom-demo
kubectl logs -f deployment/oom-demo
```
> 💡 **Resultado esperado:** verás completar los `15` pasos (`~38–40 MiB / 32 MiB` en el mensaje) sin morir, `STATUS: Running` (`1/1`) con `RESTARTS: 0`, y en **Grafana** la línea verde subirá hasta `~40 MiB` y quedará **plana y estable** debajo del nuevo límite naranja de `64 MiB`.
>
> ⚠️ **¿Te salió `error: Metrics API not available` al usar `kubectl top`?**  
> Kind no incluye `metrics-server` por defecto. Para habilitar `kubectl top pod` y las gráficas básicas de Headlamp:
> ```bash
> kubectl apply -f https://github.com/kubernetes-sigs/metrics-server/releases/latest/download/components.yaml
> kubectl patch deployment metrics-server -n kube-system --type='json' \
>   -p='[{"op": "add", "path": "/spec/template/spec/containers/0/args/-", "value": "--kubelet-insecure-tls"}]'
> kubectl wait --for=condition=Available deployment/metrics-server -n kube-system --timeout=90s
> kubectl top pod -l app=oom-demo
> ```
>
> 📊 **¿Cómo monitorear la RAM histórica en producción?**  
> `kubectl top` (y las gráficas en vivo de **Headlamp**) dependen de `metrics-server`, que muestrea cada 15–60s y **no guarda historial** cuando un Pod muere rápido por `OOMKilled`.  
> Para conservar la gráfica exacta de `container_memory_working_set_bytes` antes y después de un `OOMKilled`, conecta tu clúster con **Prometheus + Grafana** siguiendo el [**Lab 09 de Blindando-Kubernetes**](https://github.com/edwinbermudez91/blindando-kubernetes/tree/main/09-monitoring-prometheus-grafana).

---

## 🏢 Lab 3: `Namespace`, `ResourceQuota` y `LimitRange`

### 🧩 ¿Qué es cada ítem en `03-namespace-resourcequota-limitrange.yaml`?
- **`Namespace: kubecafe-sucursal`:** frontera lógica para aislar los recursos de una sucursal o equipo.
- **`ResourceQuota: cuota-sucursal`:** presupuesto global del Namespace (`pods: "4"`, `requests.cpu: "500m"`, `requests.memory: "256Mi"`, `limits.cpu: "1"`, `limits.memory: "512Mi"`). Si un Pod nuevo hace que se supere la cuota, el API Server lo rechaza.
- **`LimitRange: limites-defecto-sucursal`:** red de seguridad por contenedor. Si alguien crea un Pod sin `resources`, inyecta automáticamente **`defaultRequest`** (`50m` CPU / `64Mi` RAM) y **`default`** (`150m` CPU / `128Mi` RAM).
- **`Pod: barista-con-limites`:** Pod intencionalmente creado **sin** sección `resources` para comprobar que el `LimitRange` los agrega solo.

### Paso 1: Crea el `Namespace` (`03a-namespace.yaml`)
```bash
kubectl apply -f semana-05-operacion-seguridad/1.ejemplos/03a-namespace.yaml
kubectl get namespace kubecafe-sucursal
```
> 💡 **Qué observar:** el `Namespace` se crea vacío (`STATUS: Active`), listo para aislar los recursos de la sucursal.

### Paso 2: Aplica el `ResourceQuota` (`03b-resourcequota.yaml`)
```bash
kubectl apply -f semana-05-operacion-seguridad/1.ejemplos/03b-resourcequota.yaml
kubectl describe resourcequota cuota-sucursal -n kubecafe-sucursal
```
> 💡 **Qué observar:** el presupuesto global queda activo con **`Used: 0`** frente a los topes **`Hard`** (`pods: 4`, `requests.cpu: 500m`, `requests.memory: 256Mi`, `limits.cpu: 1`, `limits.memory: 512Mi`).

### Paso 3: Aplica el `LimitRange` (`03c-limitrange.yaml`)
```bash
kubectl apply -f semana-05-operacion-seguridad/1.ejemplos/03c-limitrange.yaml
kubectl describe limitrange limites-defecto-sucursal -n kubecafe-sucursal
```
> 💡 **Qué observar:** verás configurados **`Default Request`** (`cpu: 50m`, `memory: 64Mi`) y **`Default Limit`** (`cpu: 150m`, `memory: 128Mi`) para cualquier contenedor que no declare `resources`.

### Paso 4: Despliega el `Pod` sin `resources` (`03d-pod-sin-limites.yaml`) y valida la inyección
```bash
kubectl apply -f semana-05-operacion-seguridad/1.ejemplos/03d-pod-sin-limites.yaml
kubectl wait --for=condition=ready pod/barista-con-limites -n kubecafe-sucursal --timeout=60s

# 1. Comprueba que barista-con-limites recibió Limits y Requests automáticamente
kubectl describe pod barista-con-limites -n kubecafe-sucursal | grep -A 6 "Limits"

# 2. Revisa cómo subió el consumo acumulado en el ResourceQuota (de 0 a 1/4 pods)
kubectl describe resourcequota cuota-sucursal -n kubecafe-sucursal
```
> 💡 **Respuesta esperada:** aunque `03d-pod-sin-limites.yaml` no declara `resources`, verás `Limits: cpu 150m, memory 128Mi` y `Requests: cpu 50m, memory 64Mi` inyectados por el `LimitRange`, y el `ResourceQuota` mostrando `pods: 1 / 4` junto con el consumo acumulado. *(También conservamos [`03-namespace-resourcequota-limitrange.yaml`](./03-namespace-resourcequota-limitrange.yaml) con los 4 recursos juntos para referencia o limpieza rápida).*

---

## 🛡️ Lab 4: Endurecimiento de Contenedor (`SecurityContext`)

### 🧩 ¿Qué es cada ítem en `04-security-context-nonroot.yaml`?
- **`runAsNonRoot: true` + `runAsUser: 10001` + `runAsGroup: 10001`:** obliga al contenedor a ejecutarse con un usuario sin privilegios (`UID 10001`), nunca como `root` (`UID 0`).
- **`seccompProfile.type: RuntimeDefault`:** activa el filtro estándar de llamadas al sistema (*syscalls*) del runtime de contenedores para bloquear llamadas peligrosas al kernel.
- **`allowPrivilegeEscalation: false`:** impide que un proceso hijo obtenga más privilegios que su proceso padre (por ejemplo, vía binarios `setuid`).
- **`readOnlyRootFilesystem: true`:** monta todo el sistema de archivos raíz (`/`, `/etc`, `/usr`) en **solo lectura**, evitando que un atacante modifique binarios o escriba malware en disco.
- **`capabilities.drop: ["ALL"]`:** elimina todas las *Linux Capabilities* extra del contenedor (principio de mínimo privilegio a nivel de kernel).
- **`volumeMounts: /tmp` (`emptyDir: {}`):** como el rootfs es de solo lectura, le damos una carpeta temporal (`emptyDir`) únicamente en `/tmp` si la app necesita escribir archivos temporales.

### Paso 1: Despliega el Pod y valida usuario No-Root (`runAsNonRoot: true`, `runAsUser: 10001`, `runAsGroup: 10001`)
```bash
kubectl apply -f semana-05-operacion-seguridad/1.ejemplos/04-security-context-nonroot.yaml
kubectl wait --for=condition=ready pod/pod-endurecido --timeout=60s

# 1. Comprueba el UID/GID con el que corre el proceso
kubectl exec pod-endurecido -- id

# 2. Verifica el dueño del proceso activo y que no puede administrar usuarios
kubectl exec pod-endurecido -- ps -o uid,gid,comm
kubectl exec pod-endurecido -- adduser prueba 2>&1 || echo "Bloqueado: sin privilegios de root"
```
> 💡 **Respuesta esperada:**
> ```text
> uid=10001 gid=10001 groups=10001
> adduser: permission denied (or must be root)
> Bloqueado: sin privilegios de root
> ```
> Confirma que el contenedor **no** corre como `root` (`uid=0`), aplicando `runAsNonRoot: true`, `runAsUser: 10001` y `runAsGroup: 10001`.

### Paso 2: Prueba `readOnlyRootFilesystem: true` vs `/tmp` escribible (`emptyDir`)
```bash
# 1. Verifica a nivel de montaje que / está en solo lectura (ro) y /tmp en lectura-escritura (rw)
kubectl exec pod-endurecido -- mount | grep -E " on / | on /tmp "

# 2. Intentar escribir en /etc o modificar /bin falla por readOnlyRootFilesystem: true
kubectl exec pod-endurecido -- touch /etc/prueba.txt || echo "Bloqueado por readOnlyRootFilesystem"
kubectl exec pod-endurecido -- sh -c 'echo hack > /bin/malicioso' 2>&1 || echo "Sistema de archivos protegido"

# 3. Escribir en /tmp sí funciona gracias al emptyDir montado en /tmp
kubectl exec pod-endurecido -- sh -c 'echo "dato temporal" > /tmp/ok.txt && cat /tmp/ok.txt && ls -l /tmp/ok.txt'
```
> 💡 **Respuesta esperada:**
> ```text
> ... on / ... (ro, ...)
> ... on /tmp ... (rw, ...)
> touch: /etc/prueba.txt: Read-only file system
> Bloqueado por readOnlyRootFilesystem
> dato temporal
> -rw-r--r--    1 10001    10001           14 ... /tmp/ok.txt
> ```
> Cualquier escritura fuera de `/tmp` es rechazada por el kernel (`readOnlyRootFilesystem: true`), mientras `/tmp` funciona gracias al volumen temporal `emptyDir`.

### Paso 3: Comprueba `allowPrivilegeEscalation: false`, `capabilities.drop: ["ALL"]` y `seccompProfile: RuntimeDefault`
```bash
# 1. Inspecciona los flags reales del proceso en el kernel Linux (/proc/self/status)
kubectl exec pod-endurecido -- grep -E "NoNewPrivs|CapInh|CapPrm|CapEff|Seccomp" /proc/self/status

# 2. Prueba práctica de capabilities.drop: ALL (ping requiere CAP_NET_RAW y es rechazado)
kubectl exec pod-endurecido -- ping -c 1 127.0.0.1 2>&1 || echo "Bloqueado por capabilities.drop: ALL"
```
> 💡 **Respuesta esperada:**
> ```text
> CapInh: 0000000000000000
> CapPrm: 0000000000000000
> CapEff: 0000000000000000
> NoNewPrivs:     1
> Seccomp:        2
> Seccomp_filters:        1
> ping: permission denied (are you root?)
> Bloqueado por capabilities.drop: ALL
> ```
> - **`CapInh`, `CapPrm`, `CapEff: 0000000000000000`** ➔ **`capabilities.drop: ["ALL"]`**: en Linux, las *capabilities* dividen los poderes de `root` en permisos individuales (`CAP_NET_RAW`, `CAP_CHOWN`, `CAP_SYS_ADMIN`, etc.). Esos 16 ceros en hexadecimal indican **0 bits activos** (ni heredables `CapInh`, ni permitidas `CapPrm`, ni efectivas `CapEff`). Por eso `ping` falla al no tener `CAP_NET_RAW`.
> - **`NoNewPrivs: 1`** ➔ **`allowPrivilegeEscalation: false`**: `1` significa activado; ni este proceso ni ningún subproceso hijo podrá ganar más privilegios jamás (ni siquiera usando binarios con bit `setuid`).
> - **`Seccomp: 2` y `Seccomp_filters: 1`** ➔ **`seccompProfile.type: RuntimeDefault`**: `0` = desactivado, `1` = estricto, **`2` = modo filtro**; `Seccomp_filters: 1` confirma que `containerd` aplicó **1 filtro activo** de *syscalls* para bloquear llamadas peligrosas al kernel.

### Paso 4: Inspecciona el `SecurityContext` aplicado y prueba negativa con `UID 0`
```bash
# 1. Revisa la política aplicada en el API Server
kubectl get pod pod-endurecido -o jsonpath='{.spec.securityContext}{"\n"}{.spec.containers[0].securityContext}{"\n"}'

# 2. Prueba negativa: si runAsNonRoot: true intenta arrancar con UID 0, Kubernetes lo rechaza
kubectl run prueba-root-bloqueado --image=busybox:1.36 --restart=Never \
  --overrides='{"spec":{"securityContext":{"runAsNonRoot":true,"runAsUser":0}}}' -- sleep 5 2>&1 || true
kubectl delete pod prueba-root-bloqueado --ignore-not-found
```
> 💡 **Respuesta esperada:** el API Server / Kubelet bloquea el Pod (`runAsNonRoot` no permite `runAsUser: 0` ni imágenes que arranquen como `root`).

---

## 🪪 Lab 5: Control de Acceso `RBAC` (`ServiceAccount` + `Role` + `RoleBinding`)

### 🧩 ¿Qué es cada recurso en el Lab 5 (`05a`–`05c`)?
- **`ServiceAccount: barista-readonly`:** la identidad (carnet) dentro del namespace `default` que usará un Pod o aplicación para hablar con el API Server.
- **`Role: lector-pods-role`:** define **qué se puede hacer** dentro del namespace `default`:
  - `apiGroups: [""]` (grupo *core* de Kubernetes).
  - `resources: ["pods"]` (solo sobre Pods, no Secrets ni Deployments).
  - `verbs: ["get", "list", "watch"]` (únicamente lectura, sin `create` ni `delete`).
- **`RoleBinding: asignar-lector-pods`:** el puente que conecta el `subject` (`ServiceAccount: barista-readonly`) con el `roleRef` (`Role: lector-pods-role`). Sin un `RoleBinding`, el `Role` no aplica a nadie.

### Paso 1: Crea el `ServiceAccount` (`05a-serviceaccount.yaml`) — identidad sin permisos aún
```bash
kubectl apply -f semana-05-operacion-seguridad/1.ejemplos/05a-serviceaccount.yaml
kubectl get serviceaccount barista-readonly

# Comprueba que, aunque la identidad existe, todavía NO tiene ningún permiso
kubectl auth can-i get pods --as=system:serviceaccount:default:barista-readonly
```
> 💡 **Respuesta esperada:**
> ```text
> serviceaccount/barista-readonly created
> NAME               SECRETS   AGE
> barista-readonly   0         ...
> no
> ```

### Paso 2: Crea el `Role` (`05b-role.yaml`) — define los permisos en `default`
```bash
kubectl apply -f semana-05-operacion-seguridad/1.ejemplos/05b-role.yaml
kubectl describe role lector-pods-role

# Sigue respondiendo "no" porque el Role aún no está asignado al ServiceAccount
kubectl auth can-i get pods --as=system:serviceaccount:default:barista-readonly
```
> 💡 **Respuesta esperada:** verás `PolicyRule: Resources: pods | Verbs: [get list watch]`, y `can-i` sigue en **`no`** hasta que exista el `RoleBinding`.

### Paso 3: Crea el `RoleBinding` (`05c-rolebinding.yaml`) — conecta identidad + rol
```bash
kubectl apply -f semana-05-operacion-seguridad/1.ejemplos/05c-rolebinding.yaml
kubectl describe rolebinding asignar-lector-pods
```
> 💡 **Respuesta esperada:** verás `Role: Role/lector-pods-role` vinculado a `Subjects: ServiceAccount barista-readonly (default)`.

### Paso 4: Valida permisos positivos y negativos con `kubectl auth can-i`
```bash
# 1. ¿Puede leer y listar Pods en default? -> SÍ
kubectl auth can-i get pods --as=system:serviceaccount:default:barista-readonly
kubectl auth can-i list pods --as=system:serviceaccount:default:barista-readonly

# 2. ¿Puede borrar Pods o leer Secrets? -> NO
kubectl auth can-i delete pods --as=system:serviceaccount:default:barista-readonly
kubectl auth can-i get secrets --as=system:serviceaccount:default:barista-readonly

# 3. ¿Puede leer Pods en otro namespace (ej. kube-system)? -> NO (el Role es por namespace)
kubectl auth can-i get pods -n kube-system --as=system:serviceaccount:default:barista-readonly

# 4. Lista completa de permisos efectivos asignados al ServiceAccount
kubectl auth can-i --list --as=system:serviceaccount:default:barista-readonly
```
> 💡 **Respuesta esperada:**
> - `get pods` y `list pods` (en `default`) ➔ **`yes`**
> - `delete pods`, `get secrets` y `get pods -n kube-system` ➔ **`no`**
> - `can-i --list` muestra `pods` con `[get list watch]` (junto con permisos básicos de descubrimiento de API).

---

## 🧱 Lab 6: Aislamiento de Red con `NetworkPolicy` (3 Ejercicios)

> ⚠️ **Requisito:** las `NetworkPolicy` requieren un CNI que las implemente (como **Cilium** o **Calico**; en `setup-lab.sh` e `iximiuz` ya viene activo).

### 🧩 ¿Qué es cada recurso del laboratorio?
- **`Pod: bd-secreta` (`app=bd-secreta`) + `Service: bd-secreta-svc`:** servicio interno en puerto `80`.
- **`Pod: app-autorizada` (`rol=backend`) vs `Pod: app-intrusa` (`rol=externo`):** clientes en `default`.
- **`NetworkPolicy: solo-backend-a-bd`:** permite `Ingress` al puerto `80` únicamente desde Pods con `rol=backend` en `default`.
- **`NetworkPolicy: default-deny-all-ingress`:** patrón *Zero Trust* (`podSelector: {}`) que bloquea todo el tráfico entrante en el namespace hasta que otra política lo habilite.
- **`Namespace: kubecafe-externo` + `permitir-ns-autorizado`:** demuestra el aislamiento entre namespaces usando `namespaceSelector` + `podSelector`.

---

### Ejercicio 1: Red plana por defecto vs. `NetworkPolicy` Pod-a-Pod

#### Paso 1: Despliega Pods y Service **sin** `NetworkPolicy` (`06a-pods-y-servicio.yaml`)
```bash
kubectl apply -f semana-05-operacion-seguridad/1.ejemplos/06a-pods-y-servicio.yaml
kubectl wait --for=condition=ready pod/bd-secreta pod/app-autorizada pod/app-intrusa --timeout=60s

# Sin NetworkPolicy, AMBOS clientes conectan sin restricción:
kubectl exec app-autorizada -- wget -qO- --timeout=2 http://bd-secreta-svc | grep title
kubectl exec app-intrusa -- wget -qO- --timeout=2 http://bd-secreta-svc | grep title
```
> 💡 **Respuesta esperada:** ambos devuelven `<title>Welcome to nginx!</title>`. Por defecto, Kubernetes tiene red plana (todos los Pods hablan con todos).

#### Paso 2: Aplica `solo-backend-a-bd` (`06b-netpol-solo-backend.yaml`) y prueba
```bash
kubectl apply -f semana-05-operacion-seguridad/1.ejemplos/06b-netpol-solo-backend.yaml
kubectl describe networkpolicy solo-backend-a-bd

# 1. app-autorizada (rol=backend) -> CONECTA (HTTP 200)
kubectl exec app-autorizada -- wget -qO- --timeout=2 http://bd-secreta-svc | grep title

# 2. app-intrusa (rol=externo) -> BLOQUEADA (timeout)
kubectl exec app-intrusa -- wget -qO- --timeout=2 http://bd-secreta-svc || echo "Bloqueada por NetworkPolicy"
```
> 💡 **Respuesta esperada:** `app-autorizada` sigue viendo `<title>Welcome to nginx!</title>`, mientras `app-intrusa` falla con `wget: download timed out` e imprime **`Bloqueada por NetworkPolicy`**.

---

### Ejercicio 2: Patrón *Zero Trust* (`Default Deny`) + Políticas Aditivas

```bash
# 1. Aplica default-deny-all-ingress y retira temporalmente solo-backend-a-bd
kubectl apply -f semana-05-operacion-seguridad/1.ejemplos/06c-netpol-default-deny.yaml
kubectl delete networkpolicy solo-backend-a-bd

# 2. Comprueba que AHORA nadie entra (ni app-autorizada)
kubectl exec app-autorizada -- wget -qO- --timeout=2 http://bd-secreta-svc || echo "Todo bloqueado por default-deny"

# 3. Vuelve a aplicar solo-backend-a-bd SIN borrar default-deny (las políticas se suman)
kubectl apply -f semana-05-operacion-seguridad/1.ejemplos/06b-netpol-solo-backend.yaml
kubectl exec app-autorizada -- wget -qO- --timeout=2 http://bd-secreta-svc | grep title
kubectl exec app-intrusa -- wget -qO- --timeout=2 http://bd-secreta-svc || echo "app-intrusa sigue bloqueada"
```
> 💡 **Respuesta esperada:** con solo `default-deny-all-ingress`, `app-autorizada` queda bloqueada; al sumar `solo-backend-a-bd`, `app-autorizada` recupera acceso y `app-intrusa` sigue bloqueada. Las `NetworkPolicy` son **aditivas (OR)**, nunca se restan.

---

### Ejercicio 3: Tráfico entre Namespaces (`namespaceSelector` + `podSelector`)

```bash
# 1. Crea el namespace kubecafe-externo, cliente-externo (rol=backend) y la política permitir-ns-autorizado
kubectl apply -f semana-05-operacion-seguridad/1.ejemplos/06d-ns-externo-y-politica.yaml
kubectl wait --for=condition=ready pod/cliente-externo -n kubecafe-externo --timeout=60s

# 2. Prueba desde otro namespace ANTES de etiquetarlo -> BLOQUEADO
kubectl exec -n kubecafe-externo cliente-externo -- wget -qO- --timeout=2 http://bd-secreta-svc.default.svc.cluster.local || echo "Namespace no autorizado"

# 3. Etiqueta el namespace con acceso=autorizado y vuelve a probar -> CONECTA
kubectl label namespace kubecafe-externo acceso=autorizado
kubectl exec -n kubecafe-externo cliente-externo -- wget -qO- --timeout=2 http://bd-secreta-svc.default.svc.cluster.local | grep title
```
> 💡 **Respuesta esperada:** aunque `cliente-externo` tiene `rol=backend`, al estar en otro namespace queda bloqueado hasta que `kubecafe-externo` recibe la etiqueta `acceso=autorizado`.

---

## 🧹 Limpieza de los Ejemplos
```bash
kubectl delete ns kubecafe-externo --ignore-not-found
kubectl delete -f semana-05-operacion-seguridad/1.ejemplos/06d-ns-externo-y-politica.yaml --ignore-not-found
kubectl delete -f semana-05-operacion-seguridad/1.ejemplos/06c-netpol-default-deny.yaml --ignore-not-found
kubectl delete -f semana-05-operacion-seguridad/1.ejemplos/06b-netpol-solo-backend.yaml --ignore-not-found
kubectl delete -f semana-05-operacion-seguridad/1.ejemplos/06a-pods-y-servicio.yaml --ignore-not-found
kubectl delete -f semana-05-operacion-seguridad/1.ejemplos/05c-rolebinding.yaml --ignore-not-found
kubectl delete -f semana-05-operacion-seguridad/1.ejemplos/05b-role.yaml --ignore-not-found
kubectl delete -f semana-05-operacion-seguridad/1.ejemplos/05a-serviceaccount.yaml --ignore-not-found
kubectl delete -f semana-05-operacion-seguridad/1.ejemplos/04-security-context-nonroot.yaml --ignore-not-found
kubectl delete -f semana-05-operacion-seguridad/1.ejemplos/03-namespace-resourcequota-limitrange.yaml --ignore-not-found
kubectl delete -f semana-05-operacion-seguridad/1.ejemplos/02-recursos-limits-oomkilled.yaml --ignore-not-found
kubectl delete -f semana-05-operacion-seguridad/1.ejemplos/01-probes-salud-startup-liveness-readiness.yaml --ignore-not-found
```
