# 📔 Bitácora de Aprendizaje — 🛡️ Semana 05: Salud, Límites y Seguridad (RBAC)

> ⛵ **Tripulante:** [`@eandreaja`](https://github.com/eandreaja)  
> 🗓️ **Fecha de registro:** `2026-12-05`  
> 🎓 **Portafolio Principal:** [⬅️ Volver a mi Portafolio Profesional K8s](../README.md)

---

## 1️⃣ 💡 ¿Qué aprendí esta semana?

Aprendí que un Pod puede estar &#96;Running&#96; y aun así estar mal: hay que mirar &#96;RESTARTS&#96; y los eventos. Una &#96;livenessProbe&#96; que pregunta por una ruta que no existe reinicia un contenedor sano, &#96;limits.memory&#96; es un techo que, si se pasa, termina en &#96;OOMKilled&#96; con código 137, &#96;runAsNonRoot&#96; solo verifica y no cambia el usuario, y RBAC solo da lo que está escrito en el Role. Esta semana hice los 4 retos rotos; los laboratorios de la semana 05 los dejo para otro momento.

---

## 2️⃣ 🧩 ¿Qué fue lo más retador y cómo lo resolví?

En el reto 03 vi que forzar un usuario no alcanza si la imagen no está preparada: lo probé con nginx normal y &#96;runAsUser: 10001&#96;, y falló con &#96;Permission denied&#96; al crear su carpeta de caché, así que usé &#96;nginx-unprivileged&#96; en el puerto 8080. En el reto 02 creí que con &#96;requests&#96; igual a &#96;limits&#96; de memoria el Pod quedaba &#96;Guaranteed&#96;, pero quedó &#96;Burstable&#96; porque la CPU tenía valores distintos. En el reto 04 el título hablaba de un RoleBinding mal enlazado, pero el error estaba solo en el Role: le faltaba leer pods y le sobraba crear configmaps. También aprendí que los recursos y las probes de un Pod ya creado no se cambian con &#96;apply&#96;: hay que borrarlo y crearlo de nuevo.

---

## 3️⃣ 💻 Comandos y herramientas que practiqué

```bash
kubectl describe pod reto-01-probe
kubectl get pod reto-02-oom -o jsonpath=&#39;{.status.containerStatuses[0].lastState.terminated.reason}&#39;
kubectl top pod reto-02-oom
kubectl exec reto-03-nonroot -- id
kubectl auth can-i list pods --as=system:serviceaccount:default:auditor-reto-04
kubectl get pods --as=system:serviceaccount:default:auditor-reto-04
./scripts/verificar-reto.sh eandreaja semana-05
```

---

## 4️⃣ 🚀 Aplicación real y próximos pasos

En mi proyecto de Python quiero ponerle una liveness probe a una ruta de salud real, medir la memoria con &#96;kubectl top&#96; antes de fijar los límites, correr la app sin root y darle a cada ServiceAccount solo los permisos que necesita.

---

## 5️⃣ ❓ Dudas abiertas para revisar en clase

En el primer intento del reto 01, todo el nodo de kind se congeló unos segundos: el controller-manager, el scheduler y cilium-operator perdieron su lease y la probe dio timeout. ¿Qué suele causar eso en kind sobre WSL y cómo se diagnostica?

---

<div align="center">
  <sub>🏔️☕ Bitácora registrada en <b><a href="https://github.com/edwinbermudez91/Fundamentos-Kubernetes">De Cero a Capitán en Kubernetes — Cloud Native Medellín (CNCF)</a></b></sub>
</div>
