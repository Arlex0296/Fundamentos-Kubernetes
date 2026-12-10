# 📔 Bitácora de Navegación — Semana 05

## 🧭 Resumen de la Semana
* **Tripulante:** `@aiops88`
* **Módulo:** `Semana 05 — 🛡️ Operación, Salud y Seguridad`
* **Fecha:** `2026-12-10`
* **Resultado:** 4/4 retos resueltos y verificados en el clúster local.

---

## 1️⃣ 🧩 Diagnóstico y resolución

Los cuatro retos son mecanismos de control que actúan **después** de que el Pod fue aceptado: el kubelet, el kernel o el autorizador del API Server toman una decisión sobre un objeto válido.

| Reto | Mecanismo | Quién actúa | Síntoma | Causa raíz | Corrección |
| :---: | :--- | :--- | :--- | :--- | :--- |
| 01 | `livenessProbe` | Kubelet | Reinicios en bucle | Ruta con 404 | `path: /` |
| 02 | `limits.memory` | Kernel (cgroup) | `OOMKilled`, exit 137 | Límite de 8Mi para un proceso de ~24Mi más el intérprete | `64Mi` |
| 03 | `securityContext.runAsNonRoot` | Kubelet | `CreateContainerConfigError` | Imagen que arranca como root | `nginx-unprivileged` en `8080` |
| 04 | RBAC | Autorizador del API Server | `can-i` → `no` | Role sobre `configmaps` con `create` | `pods` con `get`, `list` |

**Liveness mal configurada provoca la caída que pretende evitar.** La sonda reinicia el contenedor cuando falla. Con una ruta que devuelve 404, un nginx sano se reiniciaba cada `periodSeconds × failureThreshold` (6 s). La ruta de una sonda debe verificar que el proceso responde, sin depender de recursos externos.

**El límite de memoria lo aplica el kernel, no Kubernetes.** Al superar `limits.memory`, el kernel termina el proceso con SIGKILL (137 = 128 + 9) y el kubelet solo informa `OOMKilled`. A diferencia de la CPU, que se limita frenando el proceso, la memoria no se puede limitar sin matarlo.

**`runAsNonRoot` se evalúa contra el usuario de la imagen.** El kubelet compara la política con el `USER` de la imagen antes de arrancarla. La corrección cambia la imagen y mantiene la política. Un proceso sin privilegios no puede abrir puertos menores a 1024, por eso la imagen escucha en `8080`.

**RBAC es aditivo y por verbo.** Un Role enumera recursos y verbos permitidos; todo lo demás se deniega. El RoleBinding estaba bien: el problema era el contenido del Role. `kubectl auth can-i --as` verifica el permiso efectivo sin necesidad de un token.

---

## 2️⃣ 💻 Comandos y herramientas utilizados

```bash
kubectl describe pod <pod>              # Liveness probe failed, Last State: OOMKilled, Exit Code
kubectl get pods -w                     # RESTARTS en aumento
kubectl auth can-i list pods --as=system:serviceaccount:default:auditor-reto-04
kubectl get role,rolebinding -o wide
```

---

## 3️⃣ 🚀 Aplicación en Kubernetes y producción

- **Sondas:** `readinessProbe` para recibir tráfico, `livenessProbe` solo para detectar bloqueos, y `startupProbe` para arranques lentos. Una liveness agresiva convierte una lentitud temporal en reinicios en cascada.
- **Memoria:** `requests` igual a `limits` en memoria evita *overcommit* y desalojos; dimensionar con el consumo medido (`kubectl top`, métricas de Prometheus).
- **Seguridad del Pod:** `runAsNonRoot`, `readOnlyRootFilesystem`, `allowPrivilegeEscalation: false` y `capabilities.drop: ["ALL"]`, exigidos con Pod Security Admission en modo `restricted`.
- **RBAC:** mínimo privilegio, un ServiceAccount por aplicación y `automountServiceAccountToken: false` cuando el Pod no consulta la API.

---

<div align="center">
  <sub>☕ Parte de mi Portafolio Profesional de Aprendizaje en <b><a href="https://github.com/edwinbermudez91/Fundamentos-Kubernetes">De Cero a Capitán en Kubernetes — Cloud Native Medellín (CNCF)</a></b></sub>
</div>
