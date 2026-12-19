# 📔 Bitácora de Aprendizaje — 🛡️ Semana 05: Salud, Límites y Seguridad (RBAC)

> ⛵ **Tripulante:** [`@Cuburi`](https://github.com/Cuburi)  
> 🗓️ **Fecha de registro:** `2026-12-10`  
> 🎓 **Portafolio Principal:** [⬅️ Volver a mi Portafolio Profesional K8s](../README.md)

---

## 1️⃣ 💡 ¿Qué aprendí esta semana?

- Aprendi las bases para entender y como aplicar los probes y  RBAC

---

## 2️⃣ 🧩 ¿Qué fue lo más retador y cómo lo resolví?

- Entender de manera clara la aplciacion de los roles por medio del rolBinding

---

## 3️⃣ 💻 Comandos y herramientas que practiqué

```bash
kubectl get pods -o wide
kubectl describe pod <nombre-pod>
```

---

## 4️⃣ 🚀 Aplicación real y próximos pasos

kubectl auth can-i list pods   --as=...
kubectl auth can-i get pods    --as=...
kubectl auth can-i delete pods --as=...
kubectl auth can-i create configmaps --as=...

---

<div align="center">
  <sub>🏔️☕ Bitácora registrada en <b><a href="https://github.com/edwinbermudez91/Fundamentos-Kubernetes">De Cero a Capitán en Kubernetes — Cloud Native Medellín (CNCF)</a></b></sub>
</div>
