# Semana 02 — Deployments, Réplicas y Autorreparación

## Modelo

```
Deployment ──crea──► ReplicaSet ──crea y cuenta──► Pods
              selector (filtro)             labels (identidad)
```

El ReplicaSet mantiene la cantidad de réplicas contando los Pods que coinciden con `spec.selector`. Las etiquetas del template deben contener todas las del selector.

## Reto 01 — Selector que no coincide con el template

| Evidencia | Diagnóstico |
| --- | --- |
| `selector does not match template labels` | `matchLabels: app=cafeteriamovil-api` contra `labels: app=etiqueta-equivocada-web` |

**Corrección:** etiqueta del template alineada al selector (`app: cafeteriamovil-api`). Se corrige el template porque el selector de un Deployment existente es inmutable y otros recursos (Services) seleccionan por esa etiqueta. Verificado con `kubectl get deployment,replicaset,pods --show-labels` (3 réplicas) y autorreparación al eliminar un Pod.

## Reto 02 — Imagen inexistente y rollback

| Evidencia | Diagnóstico |
| --- | --- |
| `0/3 READY`, Pods en `ImagePullBackOff` | `image: nginx:version-fantasma-prod-999` no existe en el registry |
| `rollout status` → `timed out waiting for the condition` | El rollout nunca alcanza réplicas disponibles |
| `rollout history` → solo revisión 1 | No existe una revisión sana previa a la cual volver |

**Corrección:** roll forward a `nginx:alpine`. `rollout undo` no aplica porque la única revisión era la defectuosa. Verificado con `kubectl rollout status` (`successfully rolled out`) y `kubectl rollout history` (revisión 2). Cada revisión corresponde a un ReplicaSet: el anterior queda escalado a 0 y es el que permite un rollback posterior.

## Reto 03 — Estrategia de rollout inválida

| Evidencia | Diagnóstico |
| --- | --- |
| `strict decoding error: unknown field "spec.strategy.maxSurge"` | `maxSurge` y `maxUnavailable` fuera del bloque `rollingUpdate` |
| `type: Rollingupdates` | Valor inválido: solo se admiten `RollingUpdate` o `Recreate` (sensible a mayúsculas) |
| `error converting YAML to JSON: did not find expected key` (intermedio) | Campos indentados bajo un escalar, sin la clave padre `rollingUpdate:`. Lo rechaza kubectl antes de enviarlo |

**Corrección:** `type: RollingUpdate` con `rollingUpdate.maxSurge: 1` y `rollingUpdate.maxUnavailable: 0`: durante una actualización se crea un Pod nuevo antes de retirar uno viejo, sin bajar de 2 réplicas disponibles. El API Server valida por fases: primero la decodificación (campos inexistentes), después los valores. Verificado con `kubectl rollout status` (`successfully rolled out`).

## Reto 04 — apiVersion incompatible e indentación fuera de esquema

| Evidencia | Diagnóstico |
| --- | --- |
| `resource mapping not found ... no matches for kind "Deployment" in version "v1"` | kubectl no encuentra el tipo en el catálogo del API Server: Deployment pertenece a `apps/v1` |
| `strict decoding error: unknown field "containers", unknown field "template"` | Campos sin prefijo de ruta = ubicados en la raíz del objeto |

**Corrección:** `apiVersion: apps/v1`; `template` indentado dentro de `spec` y `containers` dentro de `template.spec`. El YAML era sintácticamente válido, por eso no hubo `error converting YAML to JSON` como sugería el enunciado: el problema era de esquema. Se corrigió en dos pasos para observar cada fase por separado. Verificado con `kubectl rollout status` (`successfully rolled out`) y 2/2 READY.