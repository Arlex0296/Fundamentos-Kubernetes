# 📔 Bitácora de Aprendizaje — 🛡️ Semana 05: Salud, Límites y Seguridad (RBAC)

> ⛵ **Tripulante:** [`@criguex`](https://github.com/criguex)  
> 🗓️ **Fecha de registro:** `2026-12-03`  
> 🎓 **Portafolio Principal:** [⬅️ Volver a mi Portafolio Profesional K8s](../README.md)

---

## 1️⃣ 💡 ¿Qué aprendí esta semana?

Aprendí a leer el estado real de un Pod más allá de `Running`/`Ready` (restartCount, lastState.terminated.reason, waiting.reason) para distinguir entre un probe mal apuntado, un OOMKilled por límite bajo y un rechazo de admisión por `securityContext`, y a verificar permisos RBAC directamente con `kubectl auth can-i --as=` en vez de leer el YAML y asumir.

---

## 2️⃣ 🧩 ¿Qué fue lo más retador y cómo lo resolví?

Lo más retador fue el reto de RBAC (04): el nombre y la pista del reto sugerían que el `RoleBinding` también estaba mal enlazado, pero al revisar línea por línea `subjects` y `roleRef` contra los nombres del `ServiceAccount` y del `Role`, confirmé que el enlace ya era correcto desde el original y que el único fallo real estaba en las reglas (`resources`/`verbs`) del `Role`. También tuve que medir en vivo cuánta memoria necesitaba realmente el proceso del reto 02 antes de fijar un límite, en vez de copiar un valor al azar.

---

## 3️⃣ 💻 Comandos y herramientas que practiqué

- `kubectl describe pod` y `kubectl get pod -o json` para leer `lastState.terminated.reason`, `state.waiting.reason` y `restartCount`.
- `kubectl auth can-i <verbo> <recurso> --as=system:serviceaccount:<ns>:<sa> -n <ns>` para probar permisos RBAC sin desplegar nada que los consuma.
- `kubectl run <pod> --image=busybox --restart=Never --command -- wget -S ...` para probar comportamiento HTTP real desde dentro del clúster, no solo el estado del Pod.
- `kubectl apply --dry-run=server` y `yamllint` para validar los manifiestos antes de aplicarlos.

---

## 4️⃣ 🚀 Aplicación real y próximos pasos

En pruebas de infraestructura, no basta con comprobar que un recurso "existe" o que un Pod está `Running`; hay que verificar el comportamiento real (código HTTP, ausencia de reinicios sostenidos, permisos efectivos) y, sobre todo, diseñar la prueba negativa primero (reproducir el fallo original) para tener certeza de que la prueba positiva realmente detecta el problema si reaparece — lo aplico igual que en mis suites de automatización, donde un caso que nunca falla con el bug presente no es una prueba, es una ilusión.

---

<div align="center">
  <sub>☕ Parte de mi Portafolio Profesional de Aprendizaje en <b><a href="https://github.com/edwinbermudez91/Fundamentos-Kubernetes">De Cero a Capitán en Kubernetes — Cloud Native Medellín (CNCF)</a></b></sub>
</div>
