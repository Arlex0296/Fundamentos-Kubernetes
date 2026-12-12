# 🧪 Ejemplos Prácticos de la Semana 06: Helm en Acción

¡Bienvenido a los laboratorios de la **Semana 06**!  
Aquí aprenderás a empaquetar, parametrizar, validar, desplegar, actualizar, revertir y probar aplicaciones en Kubernetes usando **Helm** paso a paso.

> [!NOTE]
> **¿Por qué Helm?**  
> Sin Helm, desplegar en `dev`, `qa` y `prod` obliga a duplicar y editar manualmente varios archivos YAML (`Deployment`, `Service`, `ConfigMap`...). Con Helm creas **una sola plantilla (`Chart`)** y solo cambias el archivo de configuración (`values.yaml` / `values-prod.yaml`).

Todos los comandos se ejecutan desde la raíz del repositorio (`Fundamentos-Kubernetes`):

```bash
cd Fundamentos-Kubernetes
git pull origin main
```

![Diagrama Semana 06: Ciclo de Vida con Helm](./diagrama-semana06.svg)

---

## 📑 Índice de Laboratorios

| Lab | Tema | Comandos clave | Qué comprobarás |
| :-: | :--- | :--- | :--- |
| **01** | Repositorios y Charts públicos | `helm repo add`, `helm search repo`, `helm show values`, `--dry-run --debug` | Buscar e inspeccionar Charts oficiales sin tocar el clúster |
| **02** | Anatomía de [`kubecafe-chart/`](./kubecafe-chart) | `Chart.yaml`, `values.yaml`, `values-prod.yaml`, `templates/`, `helm create` | Cómo Go Templates sustituye `{{ .Release.Name }}` y `{{ .Values.* }}` |
| **03** | Validación y entornos (`dev` vs `prod`) | `helm lint`, `helm template`, `helm install`, `-f values-prod.yaml`, `helm list` | Desplegar 2 entornos aislados desde un único Chart |
| **04** | Ciclo de vida: `upgrade`, `history` y `rollback` | `helm upgrade --set`, `helm history`, `helm get values`, `helm rollback` | Escalar, romper a propósito y revertir a una revisión sana en 1 segundo |
| **05** | Pruebas automatizadas con `helm test` | `"helm.sh/hook": test`, `helm test <release> --logs` | Verificar conectividad HTTP real dentro del clúster tras el despliegue |

---

## 📦 Lab 1: Instalar un Chart desde un Repositorio Oficial

### 💡 ¿Qué aprenderás?
Así como Docker usa Docker Hub y Ubuntu usa `apt`, Helm utiliza **repositorios de Charts** listos para instalar software estándar (Nginx, PostgreSQL, Prometheus, Harbor, Argo CD).

### 🚀 Paso a paso
```bash
# 1. Agregar el repositorio oficial de Bitnami y descargar su índice local
helm repo add bitnami https://charts.bitnami.com/bitnami
helm repo update

# 2. Buscar Charts disponibles e inspeccionar sus parámetros configurables
helm search repo bitnami/nginx
helm show values bitnami/nginx | head -n 30

# 3. Simular una instalación sin aplicar nada en Kubernetes (--dry-run --debug)
helm install demo-nginx bitnami/nginx --dry-run --debug | head -n 45
```

### 🔍 Explicación detallada
- `helm repo add bitnami ...`: registra el índice remoto bajo el alias `bitnami`.
- `helm show values ...`: muestra el `values.yaml` original del Chart para saber qué puedes personalizar con `-f` o `--set`.
- `--dry-run --debug`: **le pide a Helm renderizar todos los YAML finales y mostrar las notas (`NOTES.txt`) sin crear ningún recurso real** en el clúster.

### ✅ Respuesta esperada
```text
"bitnami" has been added to your repositories
Hang tight while we grab the latest from your chart repositories...
...Successfully got an update from the "bitnami" chart repository

NAME            CHART VERSION   APP VERSION     DESCRIPTION
bitnami/nginx   18.x.x          1.27.x          NGINX Open Source is a web server...
```
Y en el paso 3 verás las secciones `USER-SUPPLIED VALUES:`, `COMPUTED VALUES:` y `MANIFEST:` con los YAML generados en pantalla, pero `kubectl get pods` seguirá vacío porque `--dry-run` no aplica nada.

---

## 🏗️ Lab 2: Anatomía de `kubecafe-chart/` y `helm create`

### 💡 ¿Qué aprenderás?
Cómo está organizado un **Helm Chart** (`v2`) y cómo cada archivo cumple una responsabilidad específica dentro de [`kubecafe-chart/`](./kubecafe-chart).

### 🚀 Paso a paso
```bash
# 1. Inspeccionar la estructura completa de kubecafe-chart/
ls -R semana-06-helm/1.ejemplos/kubecafe-chart

# 2. Revisar metadatos y valores por defecto vs producción
cat semana-06-helm/1.ejemplos/kubecafe-chart/Chart.yaml
cat semana-06-helm/1.ejemplos/kubecafe-chart/values.yaml
cat semana-06-helm/1.ejemplos/kubecafe-chart/values-prod.yaml

# 3. (Opcional) Generar un esqueleto nuevo de práctica en /tmp sin ensuciar el repo
helm create /tmp/mi-primer-chart
```

### 🔍 Explicación archivo por archivo de `kubecafe-chart/`
- **`Chart.yaml`:** metadatos del paquete (`apiVersion: v2`, `name: kubecafe-chart`, `version: 0.1.0`, `appVersion: "1.0.0"`).
- **`values.yaml` (entorno por defecto / `dev`):** define `replicaCount: 1`, `image: nginx:alpine`, `service.type: ClusterIP` en puerto `80`, y `resources` (`25m` CPU / `32Mi` RAM).
- **`values-prod.yaml` (sobreescritura para `prod`):** solo declara lo que cambia respecto a `values.yaml`: `replicaCount: 3`, `service.type: NodePort` en el puerto `30087`, y `resources` más amplios (`50m` CPU / `64Mi` RAM).
- **`templates/deployment.yaml`:** usa `{{ .Release.Name }}-web`, `{{ .Values.replicaCount }}` y `{{- toYaml .Values.resources | nindent 12 }}` (la función `nindent 12` inserta un salto de línea e indenta 12 espacios para que el bloque YAML quede válido).
- **`templates/service.yaml`:** crea `{{ .Release.Name }}-svc` y usa condicional `{{- if and (eq .Values.service.type "NodePort") .Values.service.nodePort }}` para incluir `nodePort` únicamente cuando el tipo es `NodePort`.
- **`templates/NOTES.txt`:** mensaje dinámico que Helm imprime automáticamente en tu terminal al terminar `helm install` o `helm upgrade`.
- **`templates/tests/test-connection.yaml`:** Pod temporal con `"helm.sh/hook": test` que ejecuta `wget -qO- http://{{ .Release.Name }}-svc:{{ .Values.service.port }}`.

### ✅ Respuesta esperada
```text
semana-06-helm/1.ejemplos/kubecafe-chart:
Chart.yaml  templates  values-prod.yaml  values.yaml

semana-06-helm/1.ejemplos/kubecafe-chart/templates:
NOTES.txt  deployment.yaml  service.yaml  tests

semana-06-helm/1.ejemplos/kubecafe-chart/templates/tests:
test-connection.yaml
```

---

## 🔍 Lab 3: `helm lint`, `helm template` y Despliegue (`dev` vs `prod`)

### 💡 ¿Qué aprenderás?
Validar tu Chart antes de tocar el clúster y desplegar **dos instancias independientes** (`kubecafe-dev` y `kubecafe-prod`) a partir del mismo código fuente.

| Parámetro | `kubecafe-dev` (`values.yaml`) | `kubecafe-prod` (`values-prod.yaml`) |
| :--- | :---: | :---: |
| **`replicaCount`** | `1` Pod | `3` Pods |
| **`service.type`** | `ClusterIP` (`:80`) | `NodePort` (`:80` → `:30087`) |
| **`resources.requests`** | `25m` CPU / `32Mi` RAM | `50m` CPU / `64Mi` RAM |
| **`resources.limits`** | `100m` CPU / `64Mi` RAM | `200m` CPU / `128Mi` RAM |

### 🚀 Paso a paso
```bash
# 1. Validar sintaxis YAML, Chart.yaml y renderizado de plantillas
helm lint semana-06-helm/1.ejemplos/kubecafe-chart
helm lint semana-06-helm/1.ejemplos/kubecafe-chart \
  -f semana-06-helm/1.ejemplos/kubecafe-chart/values-prod.yaml

# 2. Renderizar localmente los manifiestos finales (sin aplicar en el clúster)
helm template kubecafe-dev semana-06-helm/1.ejemplos/kubecafe-chart

# 3. Desplegar entorno DEV (usa values.yaml por defecto)
helm install kubecafe-dev semana-06-helm/1.ejemplos/kubecafe-chart

# 4. Desplegar entorno PROD sobrescribiendo con values-prod.yaml
helm install kubecafe-prod semana-06-helm/1.ejemplos/kubecafe-chart \
  -f semana-06-helm/1.ejemplos/kubecafe-chart/values-prod.yaml

# 5. Verificar releases activos y objetos Kubernetes creados
helm list
kubectl get deployments,svc,pods -l app.kubernetes.io/name=kubecafe-chart
```

### ✅ Respuestas esperadas paso a paso

- **Paso 1 (`helm lint`):**
  ```text
  ==> Linting semana-06-helm/1.ejemplos/kubecafe-chart
  [INFO] Chart.yaml: icon is recommended

  1 chart(s) linted, 0 chart(s) failed
  ```

- **Paso 2 (`helm template kubecafe-dev`):**
  <details>
  <summary><img src="../../recursos/insignias/botones/pill-desplegar.svg" height="20" align="absmiddle" alt="Desplegar" /> &nbsp;<b>Ver los 3 manifiestos exactos que renderiza <code>helm template kubecafe-dev</code></b></summary>
  <br>

  ```yaml
  # Source: kubecafe-chart/templates/service.yaml
  apiVersion: v1
  kind: Service
  metadata:
    name: kubecafe-dev-svc
  spec:
    type: ClusterIP
    ports:
      - port: 80
        targetPort: 80
  ---
  # Source: kubecafe-chart/templates/deployment.yaml
  apiVersion: apps/v1
  kind: Deployment
  metadata:
    name: kubecafe-dev-web
  spec:
    replicas: 1
    template:
      spec:
        containers:
          - name: web
            image: "nginx:alpine"
            ports:
              - containerPort: 80
  ---
  # Source: kubecafe-chart/templates/tests/test-connection.yaml
  apiVersion: v1
  kind: Pod
  metadata:
    name: "kubecafe-dev-test-connection"
    annotations:
      "helm.sh/hook": test
  spec:
    restartPolicy: Never
    containers:
      - name: wget
        image: busybox:1.36
        command: ["wget"]
        args: ["-qO-", "http://kubecafe-dev-svc:80"]
  ```
  </details>

- **Pasos 3 y 4 (`helm install`):** verás el `NOTES.txt` personalizado de cada release:
  ```text
  NAME: kubecafe-dev
  STATUS: deployed
  REVISION: 1
  NOTES:
  ☕ ¡Release kubecafe-dev de KubeCafé desplegado con Helm!
  - Réplicas activas: 1
  - Servicio: kubecafe-dev-svc (ClusterIP:80)

  Para probar la conectividad ejecuta:
    helm test kubecafe-dev --logs
  ```
  *(Para `kubecafe-prod` verás `Réplicas activas: 3` y `kubecafe-prod-svc (NodePort:80)` en el puerto `30087`).*

- **Paso 5 (`helm list` y `kubectl get`):**
  ```text
  NAME            NAMESPACE   REVISION   UPDATED   STATUS     CHART                  APP VERSION
  kubecafe-dev    default     1          ...       deployed   kubecafe-chart-0.1.0   1.0.0
  kubecafe-prod   default     1          ...       deployed   kubecafe-chart-0.1.0   1.0.0
  ```
  `kubecafe-dev-web` mostrará `1/1` (`ClusterIP`) y `kubecafe-prod-web` mostrará `3/3` (`NodePort 80:30087/TCP`).

---

## 🔄 Lab 4: Ciclo de Vida (`upgrade`, `history` y `rollback`)

### 💡 ¿Qué aprenderás?
Cada `helm install` o `helm upgrade` crea un **Secret de revisión** en el clúster (`sh.helm.release.v1.<release>.v<N>`). Si una actualización rompe la aplicación, puedes volver a cualquier revisión anterior sana con un solo comando.

### 🚀 Paso a paso
```bash
# 1. Revisión 2: escalar el release DEV a 3 réplicas con --set
helm upgrade kubecafe-dev semana-06-helm/1.ejemplos/kubecafe-chart --set replicaCount=3

# 2. Inspeccionar historial de revisiones y valores aplicados
helm history kubecafe-dev
helm get values kubecafe-dev

# 3. Revisión 3 (fallo simulado): pasar un tag de imagen inexistente
#    Nota: --reuse-values conserva replicaCount=3 y solo cambia image.tag
helm upgrade kubecafe-dev semana-06-helm/1.ejemplos/kubecafe-chart \
  --reuse-values --set image.tag=no-existe-999

# Verificar que los nuevos Pods quedan bloqueados descargando la imagen
kubectl get pods -l app.kubernetes.io/instance=kubecafe-dev

# 4. Revertir al instante a la Revisión 2 (3 réplicas + nginx:alpine sano)
helm rollback kubecafe-dev 2
helm history kubecafe-dev
kubectl get pods -l app.kubernetes.io/instance=kubecafe-dev
```

### 🔍 Detalle importante sobre `--set` y `--reuse-values`
- En el paso 1, `--set replicaCount=3` sobreescribe solo `replicaCount` sobre `values.yaml`.
- En el paso 3, si no pasaras `--reuse-values`, Helm volvería a tomar `replicaCount: 1` de `values.yaml`. Con `--reuse-values` conserva los valores de la revisión anterior y cambia únicamente `image.tag`.
- `helm rollback kubecafe-dev 2` **no borra el historial**: crea una nueva **Revisión 4** copiando exactamente el estado de la Revisión 2 (`Description: Rollback to 2`).

### ✅ Respuestas esperadas
- **Tras el paso 3 (imagen rota):**
  `kubectl get pods` mostrará pods nuevos en `ErrImagePull` / `ImagePullBackOff`, mientras que el Deployment mantiene pods antiguos disponibles gracias al *RollingUpdate*.
- **Tras el paso 4 (`helm rollback kubecafe-dev 2`):**
  ```text
  Rollback was a success! Happy Helming!

  REVISION   UPDATED   STATUS       CHART                  APP VERSION   DESCRIPTION
  1          ...       superseded   kubecafe-chart-0.1.0   1.0.0         Install complete
  2          ...       superseded   kubecafe-chart-0.1.0   1.0.0         Upgrade complete
  3          ...       superseded   kubecafe-chart-0.1.0   1.0.0         Upgrade complete
  4          ...       deployed     kubecafe-chart-0.1.0   1.0.0         Rollback to 2
  ```
  Y los 3 Pods de `kubecafe-dev-web` vuelven a **`Running`** (`3/3 Ready`).

---

## 🧪 Lab 5: Pruebas Automatizadas con `helm test`

### 💡 ¿Qué aprenderás?
El archivo [`kubecafe-chart/templates/tests/test-connection.yaml`](./kubecafe-chart/templates/tests/test-connection.yaml) no se ejecuta durante `helm install`: solo se lanza cuando ejecutas `helm test`, gracias a la anotación `"helm.sh/hook": test`.

### 🚀 Paso a paso
```bash
# Ejecutar el Pod de prueba (busybox) y mostrar el HTML que devuelve Nginx
helm test kubecafe-dev --logs
```

### 🔍 Qué ocurre internamente
1. Helm crea un Pod efímero llamado `kubecafe-dev-test-connection`.
2. El contenedor ejecuta `wget -qO- http://kubecafe-dev-svc:80` dentro de la red del clúster.
3. Si Nginx responde `HTTP 200`, el Pod termina con código `0` (`Succeeded`), Helm imprime sus logs (`--logs`) y da la prueba por aprobada.

### ✅ Respuesta esperada
```text
NAME: kubecafe-dev
LAST DEPLOYED: ...
NAMESPACE: default
STATUS: deployed
REVISION: 4
TEST SUITE:     kubecafe-dev-test-connection
Last Started:   ...
Last Completed: ...
Phase:          Succeeded

POD LOGS: kubecafe-dev-test-connection
<!DOCTYPE html>
<html>
<head>
<title>Welcome to nginx!</title>
...
```

> 💡 **Comprobación extra:** si quieres probar también producción (`kubecafe-prod`), ejecuta `helm test kubecafe-prod --logs` y verifica `Phase: Succeeded`.

---

## 🧹 Limpieza de los Ejemplos

Al terminar, elimina ambos releases (esto borra automáticamente Deployments, Services, Pods y Secrets de historial creados por Helm):

```bash
helm uninstall kubecafe-dev kubecafe-prod || true
rm -rf /tmp/mi-primer-chart
helm list
```
> ✅ **Respuesta esperada:** `helm list` queda vacío (solo encabezados sin releases activos).
