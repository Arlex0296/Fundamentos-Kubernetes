# ❓ Preguntas Frecuentes de la Comunidad (FAQ)

Respuestas a dudas reales surgidas en las **bitácoras semanales** y sesiones en vivo del workshop **De Cero a Capitán en Kubernetes — Cloud Native Medellín (CNCF)**.

> 💡 ¿Tienes una duda nueva? Regístrala en el campo **7️⃣ ¿Te quedó alguna duda?** del [**Formulario de Bitácora Semanal**](https://github.com/edwinbermudez91/Fundamentos-Kubernetes/issues/new?template=bitacora-semanal.yml) o abre un [**Issue de Duda en Laboratorio**](https://github.com/edwinbermudez91/Fundamentos-Kubernetes/issues/new?template=01-duda-laboratorio.md).

---

## 🌱 Semana 01 — Pods y Arquitectura

### 1. ¿Cómo cambio el `command`, `args` o `resources` de un Pod sin borrarlo?
**No se puede** modificar directamente en un Pod que ya existe (`kubectl apply` responde `Forbidden`). La mayoría de los campos de `spec` en un Pod son **inmutables** por diseño (solo se permiten cambios puntuales como `image` o `activeDeadlineSeconds`).

- **En laboratorio (Pod suelto):** Debes eliminar el Pod y volver a aplicarlo:
  ```bash
  kubectl delete pod <nombre-pod>
  kubectl apply -f <archivo>.yaml
  ```
  *(O en un solo paso durante pruebas: `kubectl replace --force -f <archivo>.yaml`).*
- **En producción:** Nunca se despliegan Pods sueltos, sino un **Deployment** (Semana 02). Cuando cambias el `command` o `resources` en el Deployment, Kubernetes crea Pods nuevos con la nueva especificación y elimina los anteriores gradualmente sin caída del servicio.

### 2. ¿Por qué mi Pod se queda en estado `Pending`?
`Pending` significa que el **Scheduler** no encontró un nodo donde ubicar el Pod. La causa más común en laboratorio es pedir más `resources.requests` (CPU o RAM) de los que tiene disponibles el nodo.
- Revisa los eventos con `kubectl describe pod <nombre-pod>` (sección `Events` al final).
- Compara lo que pide el Pod con la capacidad disponible del nodo (`kubectl describe nodes`). Recuerda que `requests` es una **reserva garantizada**, no el consumo instantáneo de la app.

---

## 🔄 Semana 02 — Deployments, Réplicas y Rollouts

### 3. ¿Por qué `kubectl rollout undo` no arregló mi Deployment roto?
Si el Deployment falló en su **primera revisión** (Revisión 1), no existe una revisión anterior sana a la cual volver (`kubectl rollout history` muestra solo 1 revisión). En ese caso, debes corregir el YAML y volver a ejecutar `kubectl apply -f <archivo>.yaml`.

### 4. ¿Por qué `kubectl apply` dice que hay un campo desconocido o error de sintaxis aunque "se vea bien"?
En YAML la **indentación (espacios)** define la jerarquía y el API Server valida los errores por capas:
- Primero valida `apiVersion` y `kind` (por ejemplo, `Deployment` usa `apps/v1`, no `v1`).
- Luego valida los nombres exactos de campos en `camelCase` (`RollingUpdate`, `matchLabels`, `containerPort`).
- Si hay varios errores en el archivo, `kubectl` a veces reporta primero el error estructural antes de validar los campos internos.

---

## 🌐 Semana 03 — Services y Port-Forward

### 5. Con `kubectl port-forward`, ¿se reparte el tráfico entre todos los Pods del Deployment?
**No.** `kubectl port-forward` abre un túnel TCP directo hacia **un único Pod**. Incluso si ejecutas `kubectl port-forward svc/mi-servicio 8080:80` o `deploy/mi-app`, `kubectl` elige internamente **un solo Pod** detrás de ese recurso y envía todas tus peticiones ahí.
- Quien realmente agrupa los Pods por `labels` y **balancea el tráfico** entre todas las réplicas disponibles es el **Service** dentro del clúster (mediante `kube-proxy`) o el **Gateway / HTTPRoute** desde el exterior.

---

## 🐙 Git y Flujo del Workshop

### 6. ¿Cómo actualizo mi Fork cada semana sin perder mis soluciones?
Sigue nuestra guía visual paso a paso: [**🔄 Cómo Sincronizar tu Fork sin Conflictos**](./como-sincronizar-tu-fork.md).

---

## ⚓ Semana 06 y Proyecto Final (`Helm`, `Harbor`, `Observabilidad` y Validadores)

### 7. Al instalar el Proyecto Final con Helm me sale `no matches for kind "ServiceMonitor" in version "monitoring.coreos.com/v1"`, ¿por qué?
Porque el Chart intenta crear un `ServiceMonitor` para Prometheus, pero ese **CRD** solo existe si instalaste antes `kube-prometheus-stack` (en el namespace `monitoring`).
- **Si vas a usar observabilidad:** instala primero Prometheus y Grafana siguiendo [`proyecto-final/observability/install-monitoring.md`](../proyecto-final/observability/install-monitoring.md) y luego ejecuta `helm upgrade --install`.
- **Si aún no instalas el stack de monitoreo:** desactiva temporalmente el `ServiceMonitor` con `--set monitoring.serviceMonitor.enabled=false`.

### 8. Mis Pods fallan con `ErrImagePull: lookup harbor.local on 8.8.8.8:53`, ¿qué ocurrió?
`harbor.local` funciona para acceder desde tu navegador o máquina pivote, pero **CoreDNS dentro del clúster** no resuelve `harbor.local`.
- Dentro del clúster y en `values.yaml` / `mi-sucursal.yaml`, asegúrate de seguir la configuración de registro interno y confianza en `containerd` documentada en [`proyecto-final/registry/install-harbor.md`](../proyecto-final/registry/install-harbor.md).

### 9. En Windows o macOS, `verificar-reto.sh` o `verificar-proyecto-final.sh` me reporta errores falsos de YAML o pide `PyYAML` (`pip3 install pyyaml`)
Los validadores del repositorio ya detectan automáticamente si `python3`/`python` tiene `PyYAML` real (ignorando el alias de Microsoft Store en Windows) y usan `yamllint` o `ruby` como respaldo cuando falta `PyYAML`.
- Si aún ves el error antiguo, sincroniza tu Fork con `upstream/main` siguiendo [`como-sincronizar-tu-fork.md`](./como-sincronizar-tu-fork.md).
