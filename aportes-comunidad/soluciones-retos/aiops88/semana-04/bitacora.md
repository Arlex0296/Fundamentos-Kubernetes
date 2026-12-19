# 📔 Bitácora de Navegación — Semana 04

## 🧭 Resumen de la Semana
* **Tripulante:** `@aiops88`
* **Módulo:** `Semana 04 — 💾 Configuración y Almacenamiento`
* **Fecha:** `2026-12-10`
* **Resultado:** 5/5 retos resueltos y verificados en el clúster local.

---

## 1️⃣ 🧩 Diagnóstico y resolución

La configuración y el almacenamiento se conectan al Pod por **referencias con nombre**. El diagnóstico depende de quién resuelve cada referencia y de cuándo lo hace:

| Referencia | Quién la resuelve | Cuándo falla | Síntoma |
| :--- | :--- | :--- | :--- |
| `volumeMounts[].name` → `volumes[].name` | API Server | En el `apply` | Rechazo inmediato |
| `configMapKeyRef` / `secretKeyRef` | Kubelet, al crear el contenedor | Al arrancar | `CreateContainerConfigError` |
| ConfigMap como volumen (`items.key`) | Kubelet, al montar | Al arrancar | `ContainerCreating` + `MountVolume.SetUp failed` |
| PVC → PV | Controlador de PersistentVolume | Al crear el PVC | PVC `Pending` |

| Reto | Estado observado | Causa raíz | Corrección aplicada |
| :---: | :--- | :--- | :--- |
| 01 | `CreateContainerConfigError` | Clave `PRECIO_ESPRESSO` inexistente en el ConfigMap | `PRECIO_TINTO` |
| 02 | `CreateContainerConfigError` | Secret `secreto-inexistente` y clave `TOKEN_SECRETO` inexistentes | `credenciales-kubecafe` / `API_TOKEN` |
| 03 | PVC `Pending` | StorageClass `ssd-ultra-inexistente` y `50Gi` contra un PV `manual` de `1Gi` | `manual`, `1Gi` |
| 04 | Rechazo en `apply` | `volumeMount` a `datos-kubecafe`, volumen no declarado | `volumen-bodega` |
| 05 | `ContainerCreating` | `items.key: menu.html`; la clave real es `pagina.html` | `pagina.html` |

**Por qué el API Server solo detecta el reto 04.** El nombre de un volumen y su montaje viven en el mismo objeto, así que la referencia se valida dentro del propio Pod. Un ConfigMap, un Secret o un PV son objetos aparte que pueden crearse después: el API Server acepta la referencia y la resolución queda para el kubelet o para el controlador.

**Binding de un PVC.** Un PVC se enlaza a un PV cuando coinciden la `storageClassName` y el modo de acceso, y la capacidad del PV es mayor o igual a la solicitada. Con `50Gi` contra un PV de `1Gi` no había candidato. El evento `storageclass "manual" not found` que queda tras la corrección no impide el binding estático: indica que no existe un aprovisionador para crear volúmenes dinámicamente con esa clase.

**Secrets.** `stringData` acepta texto plano y el API Server lo almacena codificado en base64 dentro de `data`. Base64 es una codificación, no un cifrado: la protección real depende del cifrado en reposo de etcd y de RBAC.

---

## 2️⃣ 💻 Comandos y herramientas utilizados

```bash
kubectl describe pod <pod>                    # Events: CreateContainerConfigError, MountVolume.SetUp failed
kubectl get configmap <cm> -o yaml            # claves disponibles
kubectl get secrets                           # nombres de Secrets
kubectl get pv,pvc                            # Available / Bound / Pending
kubectl describe pvc <pvc>                    # motivo del Pending
kubectl logs <pod>                            # valor inyectado en la variable
kubectl exec <pod> -- cat <ruta>              # contenido del volumen montado
```

---

## 3️⃣ 🚀 Aplicación en Kubernetes y producción

- **Referencias opcionales:** `optional: true` en `configMapKeyRef`, `secretKeyRef` o un volumen de ConfigMap permite arrancar sin la clave, cuando la aplicación tiene un valor por defecto.
- **Cambios de configuración:** las variables de entorno se leen al arrancar el contenedor; los volúmenes de ConfigMap se actualizan solos (salvo con `subPath`). Un cambio en variables requiere reiniciar los Pods (`kubectl rollout restart`).
- **Secrets:** cifrado en reposo de etcd, RBAC mínimo sobre `secrets` y, en producción, un gestor externo (External Secrets, Vault, Secrets Manager) en lugar de manifiestos versionados con valores reales.
- **Almacenamiento:** aprovisionamiento dinámico con una StorageClass por defecto. `hostPath` sirve solo para laboratorio, porque ata los datos a un nodo.

---

<div align="center">
  <sub>☕ Parte de mi Portafolio Profesional de Aprendizaje en <b><a href="https://github.com/edwinbermudez91/Fundamentos-Kubernetes">De Cero a Capitán en Kubernetes — Cloud Native Medellín (CNCF)</a></b></sub>
</div>
