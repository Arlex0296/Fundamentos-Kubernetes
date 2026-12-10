# Semana 04 — Configuración y Almacenamiento

## Modelo

```
ConfigMap / Secret ──(nombre + clave)──► env (configMapKeyRef / secretKeyRef) o volumen (items.key)
PVC ──(storageClassName + accessModes + capacidad)──► PV
volumeMounts[].name ──(nombre)──► spec.volumes[].name
```

Todas las fallas de la semana son referencias por nombre que no resuelven. Las del API Server se rechazan en el `apply` (reto 04). Las que resuelve el kubelet o un controlador aparecen después, como estados del Pod o del PVC.

## Reto 01 — ConfigMap con clave inexistente

| Evidencia | Diagnóstico |
| --- | --- |
| `CreateContainerConfigError`: `couldn't find key PRECIO_ESPRESSO in ConfigMap` | El ConfigMap solo tiene `PRECIO_TINTO` y `MONEDA` |

**Corrección:** `key: PRECIO_TINTO`. Verificado: el log del Pod muestra `Precio: 3500`.

## Reto 02 — Secret con referencia rota

| Evidencia | Diagnóstico |
| --- | --- |
| `CreateContainerConfigError`: `secret "secreto-inexistente" not found` | El Secret real es `credenciales-kubecafe` con la clave `API_TOKEN` |

**Corrección:** `secretKeyRef` a `credenciales-kubecafe` / `API_TOKEN`. Verificado: Pod `Running`, log `Token cargado`.

## Reto 03 — PVC en Pending

| Evidencia | Diagnóstico |
| --- | --- |
| PVC `Pending`, PV `Available` | El PVC pedía `ssd-ultra-inexistente` y `50Gi`; el PV es `manual` de `1Gi` |

**Corrección:** `storageClassName: manual` y `storage: 1Gi`. Para el *binding*, la clase, el modo de acceso y la capacidad deben ser compatibles. Verificado: PVC `Bound` a `bodega-reto-03-pv`. El evento `storageclass "manual" not found` es esperable: no existe un objeto StorageClass `manual` para aprovisionar dinámicamente, pero el binding estático contra el PV funciona igual.

## Reto 04 — volumeMount sin volumen

| Evidencia | Diagnóstico |
| --- | --- |
| Rechazo en `apply`: `volumeMounts[0].name: Not found: "datos-kubecafe"` | El único volumen declarado es `volumen-bodega` |

**Corrección:** `volumeMounts[0].name: volumen-bodega`. Verificado: Pod `Running`.

## Reto 05 — ConfigMap como volumen con clave errónea

| Evidencia | Diagnóstico |
| --- | --- |
| `ContainerCreating`, evento `MountVolume.SetUp failed` | `items.key: menu.html`; el ConfigMap tiene `pagina.html` |

**Corrección:** `key: pagina.html`, proyectada como `index.html`. Verificado: `/usr/share/nginx/html/index.html` contiene el HTML del ConfigMap.
