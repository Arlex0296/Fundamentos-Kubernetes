# 📔 Bitácora de Aprendizaje — 🌱 Semana 01: Arquitectura de Kubernetes y Pods

> ⛵ **Tripulante:** [`@criguex`](https://github.com/criguex)  
> 🗓️ **Fecha de registro:** `2026-12-03`  
> 🎓 **Portafolio Principal:** [⬅️ Volver a mi Portafolio Profesional K8s](../README.md)

---

## 1️⃣ 💡 ¿Qué aprendí esta semana?

Un Pod puede tener varios defectos independientes, y uno de
ellos puede tapar al otro: mientras `containerPort: 80809` (fuera de rango) estuvo roto en el
reto 1, el API server ni dejaba crear el Pod, así que el error de imagen inexistente ni
alcanzaba a mostrarse. También quedó claro que `Pending` casi siempre se explica en la tabla
de `Events` de `kubectl describe pod`, con una de tres causas: taints/tolerations,
nodeSelector/affinity o recursos (`requests` de cpu/memoria) que ningún nodo puede cumplir.

---

## 2️⃣ 🧩 ¿Qué fue lo más retador y cómo lo resolví?

El reto 3 (`pod-pendiente-infinito`). El Pod
pedía `cpu: "64"` y `memory: "500Gi"`, muy por encima de lo que cualquiera de los 2 workers
del clúster puede dar (12 cpu / ~39Gi cada uno, según `kubectl get nodes -o jsonpath` sobre
`.status.allocatable`). El mensaje de `Events` fue muy explícito: `0/3 nodes are available: 1
node(s) had untolerated taint {node-role.kubernetes.io/control-plane: }, 2 Insufficient cpu,
2 Insufficient memory`, lo que además deja ver que el control-plane queda descartado de
entrada por su taint y que la cuenta real de candidatos son los 2 workers.

---

## 3️⃣ 💻 Comandos y herramientas que practiqué

`kubectl apply --dry-run=server -f <archivo>` para ver el error
de validación sin tocar el clúster, `kubectl describe pod <nombre>` (leyendo la tabla de
Events al final), `kubectl logs <nombre>` para ver la salida real de un proceso que crashea,
`kubectl get nodes -o jsonpath='{.status.allocatable}'` para revisar capacidad real de un
nodo, y `kubectl get pod -o jsonpath='{.status.phase}'` / `{.status.containerStatuses[0].
restartCount}` para medir de forma repetible si un Pod quedó realmente estable.

---

## 4️⃣ 🚀 Aplicación real y próximos pasos

Antes de reportar un defecto de despliegue como
"la imagen está mal" habría que confirmar primero que el objeto se creó de verdad (a veces el
rechazo es de validación de esquema, no de runtime); y antes de escalar un "Pending" como bug
de infraestructura, revisar Events para distinguir si es un problema de recursos reales
(hay que ajustar el request) o de política del clúster (taint/nodeSelector mal configurado).
También aplicaría la idea de corregir un campo a la vez y volver a correr `--dry-run=server`
para aislar cada causa, en vez de cambiar todo de una vez y perder la trazabilidad de cuál
cambio arregló cuál síntoma.

**Para revisar en clase:** si en un clúster productivo (no Kind) el comportamiento de "taint en el
control-plane" es siempre así por defecto, o depende del proveedor (EKS/GKE/AKS no siempre
dejan el control-plane visible como nodo para el Scheduler).

---

<div align="center">
  <sub>☕ Parte de mi Portafolio Profesional de Aprendizaje en <b><a href="https://github.com/edwinbermudez91/Fundamentos-Kubernetes">De Cero a Capitán en Kubernetes — Cloud Native Medellín (CNCF)</a></b></sub>
</div>
