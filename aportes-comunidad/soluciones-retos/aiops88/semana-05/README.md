# Semana 05 — Operación, Salud y Seguridad

## Modelo

```
Salud      → livenessProbe: el kubelet reinicia el contenedor si la sonda falla
Recursos   → limits.memory: el kernel mata el proceso que lo supera (OOMKilled, 137)
Identidad  → securityContext: con qué usuario corre el proceso
Permisos   → ServiceAccount ──RoleBinding──► Role (recursos + verbos)
```

## Reto 01 — livenessProbe con ruta inexistente

| Evidencia | Diagnóstico |
| --- | --- |
| `Liveness probe failed: HTTP probe failed with statuscode: 404`, `RESTARTS` en aumento | `path: /ruta-inexistente-999`; nginx responde 404 |

**Corrección:** `path: /`. Verificado: `Running` con 0 reinicios.

## Reto 02 — OOMKilled

| Evidencia | Diagnóstico |
| --- | --- |
| `OOMKilled`, `Exit Code 137` | El proceso reserva ~24Mi más el intérprete; `limits.memory: 8Mi` |

**Corrección:** `requests` y `limits` de memoria en `64Mi`. Verificado: `Running` con 0 reinicios.

## Reto 03 — runAsNonRoot con imagen root

| Evidencia | Diagnóstico |
| --- | --- |
| `CreateContainerConfigError`: `container has runAsNonRoot and image will run as root` | `nginx:alpine` arranca como UID 0 |

**Corrección:** `nginxinc/nginx-unprivileged:alpine` (UID 101) en el puerto `8080`, porque sin privilegios no puede abrir puertos menores a 1024. Se mantiene `runAsNonRoot: true`. Verificado: `Running`.

## Reto 04 — RBAC insuficiente

| Evidencia | Diagnóstico |
| --- | --- |
| `kubectl auth can-i list pods --as=system:serviceaccount:default:auditor-reto-04` → `no` | El Role otorgaba `create` sobre `configmaps` |

**Corrección:** `resources: ["pods"]`, `verbs: ["get", "list"]`. El RoleBinding ya era correcto. Verificado: `get pods` y `list pods` → `yes`; `create configmaps` → `no`.
