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