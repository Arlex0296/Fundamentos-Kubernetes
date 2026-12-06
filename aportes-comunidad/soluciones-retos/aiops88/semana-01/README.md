# Semana 01 — Arquitectura de Kubernetes y Pods

## Modelo de diagnóstico

```
kubectl apply
    │
    ▼
① API Server ── ¿el YAML es VÁLIDO? (tipos, rangos, campos)  ──► ❌ rechazo inmediato
    │ (lo guarda en etcd)
    ▼
② Scheduler ─── ¿en qué NODO entra?                           ──► ❌ Pending
    │
    ▼
③ Kubelet ───── baja la imagen y arranca el contenedor        ──► ❌ ErrImagePull / CrashLoop
```

Cada componente valida solo su responsabilidad, por lo que las fallas aparecen en capas. La columna `From` de los eventos identifica qué componente reportó cada una.

## Reto 01 — Pod con errores

| Capa | Síntoma | Componente | Corrección |
| --- | --- | --- | --- |
| 1 | `containerPort: Invalid value: 80809` | API Server | `containerPort: 80` (rango válido 1–65535) |
| 2 | `ErrImagePull` / `ImagePullBackOff` | Kubelet | `nginx:1.27-alpine` (tag existente y versionado) |

**Falla de entorno adicional:** el mismo `ErrImagePull` persistió con una imagen válida. El mensaje mostraba una falla de DNS (`lookup auth.docker.io on 192.168.65.254:53`). La prueba interna contra externa (`docker pull` desde el host funcionaba, `getent hosts` desde el nodo no) aisló el problema en el resolver de la red de kind. Se corrigió apuntando el `resolv.conf` del nodo a resolvers públicos. Conclusión: el `STATUS` indica la categoría de la falla; la causa está en el mensaje del evento.

```bash
kubectl apply -f 01-pod-con-errores.yaml
kubectl get pods -w
kubectl describe pod reto-01-imagen
```
## Reto 02 — Pod en CrashLoopBackOff

| Evidencia | Fuente | Diagnóstico |
| --- | --- | --- |
| `sh: echho: not found` | `kubectl logs` | Comando inexistente en el `command` del contenedor |
| `Exit Code: 127` | `kubectl describe` → `Last State` | Convención de shell para *command not found* |
| `RESTARTS` en aumento | `kubectl get pods -w` | `restartPolicy: Always` reinicia el contenedor con backoff |

**Corrección:** `echo` en lugar de `echho`. `describe` muestra el estado desde Kubernetes; `logs` muestra la salida de la aplicación. Ante un reinicio, `kubectl logs --previous` recupera la salida del contenedor anterior.

## Reto 03 — Pod en Pending

| Evidencia | Fuente | Diagnóstico |
| --- | --- | --- |
| `NODE <none>`, estado `Pending` | `kubectl get pod -o wide` | El Scheduler no asignó nodo |
| `0/1 nodes are available: Insufficient cpu, Insufficient memory` | `kubectl describe pod` → Events | `requests` de 64 CPU y 500Gi superan el `Allocatable` del nodo (14 CPU, ~7.5Gi) |

**Corrección:** `requests` de `cpu: 100m` y `memory: 16Mi`, dimensionados al consumo real de nginx en reposo. El Scheduler decide con la suma de `requests` contra el `Allocatable` del nodo, no con el uso real.

## Reto 04 — YAML rechazado por el API Server

| Fase | Error | Corrección |
| --- | --- | --- |
| Resolución de tipo | `no matches for kind "Pod" in version "v2"` | `apiVersion: v1` |
| Decodificación estricta | `unknown field "imaeg"`, `unknown field "port"` | `image`, `containerPort` |

El API Server valida por fases: un `apiVersion` inexistente detiene el análisis; la decodificación estricta reporta todos los campos desconocidos juntos. La ruta del error, sin índices, es la entrada para `kubectl explain`.