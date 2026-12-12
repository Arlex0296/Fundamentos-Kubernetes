# 📔 Bitácora de Navegación — Semana 02

## 🧭 Resumen de la Semana
* **Tripulante:** `@aiops88`
* **Módulo:** `Semana 02 — 🔄 Despliegues sin Caídas y Autorreparación`
* **Fecha:** `2026-12-06`
* **Resultado:** 4/4 retos resueltos y validados en el clúster local. Se agrega en este PR la bitácora de la semana 01, pendiente desde el [PR #210](https://github.com/edwinbermudez91/Fundamentos-Kubernetes/pull/210).

---

## 1️⃣ 🧩 Diagnóstico y resolución

Un Deployment no gestiona Pods directamente: declara el estado deseado y delega en un ReplicaSet, que mantiene la cantidad de réplicas contando los Pods que coinciden con su selector. Cada cambio en el template genera una revisión nueva, y cada revisión es un ReplicaSet distinto:

```
Deployment ──crea──► ReplicaSet (revisión N) ──crea y cuenta──► Pods
   │                  selector = filtro            labels = identidad
   └── estrategia: cómo pasa de la revisión N-1 a la N
```

Las fallas de esta semana aparecieron antes del clúster o en sus primeras etapas. Por eso, el criterio de diagnóstico fue identificar **quién emite el mensaje**:

| Mensaje | Origen | Fase |
| :--- | :--- | :--- |
| `error parsing ... converting YAML to JSON` | kubectl (local) | Sintaxis YAML |
| `resource mapping not found ... no matches for kind` | kubectl, contra el catálogo del API Server | Resolución del tipo (`apiVersion` + `kind`) |
| `strict decoding error: unknown field` | API Server | Decodificación: campos inexistentes en el esquema |
| `Invalid value` / `Unsupported value` | API Server | Validación: valores y reglas entre campos |
| `ImagePullBackOff`, `0/N READY` | Kubelet | Ejecución |

| Reto | Estado observado | Origen | Causa raíz | Corrección aplicada |
| :---: | :--- | :--- | :--- | :--- |
| 01 | Rechazo en `apply`: `selector does not match template labels` | API Server (validación) | `matchLabels: app=cafeteriamovil-api` contra `labels: app=etiqueta-equivocada-web` | Labels del template alineadas al selector |
| 02 | `0/3 READY`, `ImagePullBackOff`, `rollout status` con timeout | Kubelet | Tag `version-fantasma-prod-999` inexistente | Roll forward a `nginx:alpine` |
| 03 | Rechazo en `apply`: `unknown field "spec.strategy.maxSurge"` | API Server (decodificación) | `maxSurge`/`maxUnavailable` fuera de `rollingUpdate`; `type: Rollingupdates` | `type: RollingUpdate`, parámetros dentro de `rollingUpdate` |
| 04 | `no matches for kind "Deployment" in version "v1"`, luego `unknown field "template"` | kubectl → API Server | `apiVersion: v1`; `template` y `containers` en la raíz del objeto | `apps/v1`, jerarquía `spec.template.spec.containers` |

**Reto 01: el selector es el filtro y las labels son la identidad.** El ReplicaSet cuenta sus Pods aplicando el selector. Un template cuyas etiquetas no satisfacen ese selector crearía Pods que el controlador nunca encontraría, y el bucle de reconciliación crearía Pods sin fin. El API Server lo rechaza en la validación (*fail-fast*). Se corrigió el template y no el selector por dos razones: el selector de un Deployment existente es inmutable, y otros recursos, como los Services, seleccionan por esa etiqueta. Con 3 réplicas activas, se verificó la autorreparación eliminando un Pod: el ReplicaSet creó un reemplazo con otro nombre (`<deployment>-<hash>-<aleatorio>`).

**Reto 02: no siempre existe una revisión a la cual volver.** `kubectl rollout status` reportó `0 of 3 updated replicas are available` y terminó por timeout con un código de salida distinto de 0, la señal que un pipeline usa para marcar el despliegue como fallido. `kubectl rollout history` mostró una sola revisión, la defectuosa, así que `rollout undo` no tenía destino. Se aplicó *roll forward* con una imagen válida. Tras la corrección quedaron dos ReplicaSets: el de la revisión 1 escalado a 0 (es lo que habilita un rollback futuro) y el de la revisión 2 con 3/3. `rollout undo` vuelve a la revisión **anterior**, no a la última sana: ejecutado en ese momento, habría restaurado la imagen rota. La columna `CHANGE-CAUSE` vacía muestra que, sin la anotación `kubernetes.io/change-cause`, el historial no explica cada revisión.

**Reto 03: el API Server valida por fases, no por profundidad.** La primera respuesta listó solo los campos desconocidos (`maxSurge`, `maxUnavailable`), sin mencionar el `type` mal escrito: la decodificación verifica que cada campo exista en el esquema antes de que la validación revise sus valores. En un paso intermedio, los campos indentados bajo el escalar `type`, sin la clave padre `rollingUpdate:`, produjeron un YAML sintácticamente inválido que kubectl rechazó localmente (`did not find expected key`). Con `replicas: 2`, `maxSurge: 1` y `maxUnavailable: 0`, la actualización crea un Pod nuevo antes de retirar uno viejo y nunca baja de 2 disponibles. `Recreate`, en cambio, elimina todos los Pods antes de crear los nuevos e implica corte de servicio.

**Reto 04: un YAML válido no es un manifiesto válido.** El enunciado anticipaba `error converting YAML to JSON`, pero ese error no apareció: las claves `template` y `containers` al margen son YAML correcto, ubicado en el nivel equivocado. Se corrigió en dos pasos para observar cada rechazo. Primero, kubectl no encontró `Deployment` en `v1` en el catálogo de tipos del API Server (`kubectl api-resources`) y no envió el objeto. La sugerencia `ensure CRDs are installed first` cubre el caso de un tipo personalizado no instalado. Después, el API Server informó `unknown field "template"` sin prefijo de ruta, es decir, en la raíz del objeto. La ruta del error indica dónde **está** el campo; la ubicación correcta la define el esquema (`kubectl explain deployment.spec.template.spec.containers`).

> **Precisión sobre la bitácora de la semana 01 (reto 04):** el error `no matches for kind ... in version` lo emite kubectl al resolver el tipo contra el catálogo del API Server, antes de enviar el objeto. No es una fase de validación del API Server. La diferencia se reconoce porque el mensaje no comienza con `Error from server`.

---

## 2️⃣ 💻 Comandos y herramientas utilizados

```bash
# Estado del Deployment y su jerarquía
kubectl get deployment,replicaset,pods --show-labels   # selector, labels y propietarios
kubectl get deployment <deploy>                         # READY / UP-TO-DATE / AVAILABLE

# Rollouts
kubectl rollout status deployment/<deploy> --timeout=60s   # exit code ≠ 0 si no converge
kubectl rollout history deployment/<deploy>                # revisiones = ReplicaSets
kubectl rollout undo deployment/<deploy> [--to-revision=N] # vuelve a la anterior, no a la sana

# Esquema y validación
kubectl api-resources | Select-String deployments          # grupo/versión de un tipo
kubectl explain deployment.spec.strategy.rollingUpdate
kubectl apply --dry-run=server -f <manifiesto>             # validación completa sin persistir
```

---

## 3️⃣ 🚀 Aplicación en Kubernetes y producción

- **Rollouts como compuerta del pipeline:** `kubectl rollout status --timeout` después de cada `apply`. Su código de salida decide si el pipeline continúa o revierte; un `apply` exitoso solo confirma que el objeto fue aceptado.
- **Rollback con contexto:** registrar `kubernetes.io/change-cause` en cada cambio y usar `rollout undo --to-revision=N` hacia una revisión conocida como sana, en lugar de un `undo` a ciegas. `revisionHistoryLimit` define cuántos ReplicaSets antiguos se conservan.
- **Cero downtime:** `RollingUpdate` con `maxUnavailable: 0` mantiene la capacidad durante la actualización, pero solo es efectivo con *readiness probes*. Sin ellas, un Pod se considera disponible en cuanto arranca, aunque todavía no atienda tráfico (semana 05).
- **Etiquetas como contrato:** el selector es inmutable y los Services dependen de él. Conviene definir un esquema de labels (`app.kubernetes.io/name`, `version`, `component`) antes del primer despliegue.
- **Validación previa:** `kubectl apply --dry-run=server` o un validador de esquema en CI detecta los cuatro tipos de error de esta semana antes de tocar el clúster.

---

<div align="center">
  <sub>☕ Parte de mi Portafolio Profesional de Aprendizaje en <b><a href="https://github.com/edwinbermudez91/Fundamentos-Kubernetes">De Cero a Capitán en Kubernetes — Cloud Native Medellín (CNCF)</a></b></sub>
</div>
