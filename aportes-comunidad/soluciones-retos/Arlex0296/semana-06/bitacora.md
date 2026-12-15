# 📔 Bitácora de Aprendizaje — ⚓ Semana 06: Empaquetado con Helm (Charts y Templates)

> ⛵ **Tripulante:** [`@Arlex0296`](https://github.com/Arlex0296)  
> 🗓️ **Fecha de registro:** `2026-12-14`  
> 🎓 **Portafolio Principal:** [⬅️ Volver a mi Portafolio Profesional K8s](../README.md)

---

## 1️⃣ 💡 ¿Qué aprendí esta semana?

Aprendí que Helm permite parametrizar y versionar despliegues de Kubernetes, y que con `helm lint`, `helm template`, `helm test` y `helm rollback` puedo detectar errores antes de desplegar y volver atrás rápido si algo falla.

---

## 2️⃣ 🧩 ¿Qué fue lo más retador y cómo lo resolví?

Lo más retador fue el reto 03: el `&#123;&#123;-` borraba el salto de línea y `toYaml` generaba el YAML sin sangría, así que `resources:` quedaba pegado a `limits:` y el manifiesto era inválido. Lo resolví con `| nindent 12`, contando que `resources:` estaba a 10 espacios y sus hijos debían ir a 12.

---

## 3️⃣ 💻 Comandos y herramientas que practiqué

```bash
Helm CLI (lint, template, install, upgrade, rollback, test), Go templates con toYaml y nindent, y kubectl get endpoints para depurar Services.
```

---

## 4️⃣ 🚀 Aplicación real y próximos pasos

Lo aplicaría en el proyecto final de KubeCafé para empaquetar la aplicación como un chart reutilizable y desplegarla con Argo CD. También me sirve como base para preparar certificaciones como la CKAD, donde es clave saber desplegar y depurar aplicaciones rápido.

---

## 5️⃣ ❓ Dudas abiertas para revisar en clase

Me gustaría repasar cuándo conviene usar `helm upgrade --install` frente a `helm install`, y cómo manejar varios archivos de valores (`-f values.yaml -f values-prod.yaml`) para distintos ambientes, sobre todo el orden en que se sobrescriben.

---

<div align="center">
  <sub>🏔️☕ Bitácora registrada en <b><a href="https://github.com/edwinbermudez91/Fundamentos-Kubernetes">De Cero a Capitán en Kubernetes — Cloud Native Medellín (CNCF)</a></b></sub>
</div>
