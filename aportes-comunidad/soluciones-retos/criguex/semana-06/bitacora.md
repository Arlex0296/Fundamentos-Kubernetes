# 📔 Bitácora de Aprendizaje — ⚓ Semana 06: Empaquetado y Despliegues con Helm

> ⛵ **Tripulante:** [`@criguex`](https://github.com/criguex)  
> 🗓️ **Fecha de registro:** `2026-12-03`  
> 🎓 **Portafolio Principal:** [⬅️ Volver a mi Portafolio Profesional K8s](../README.md)

---

## 1️⃣ 💡 ¿Qué aprendí esta semana?

Helm es el empaquetador de Kubernetes: toma todos los manifiestos y los convierte en un "kit" (un chart) con perillas (`values.yaml`) para personalizar cada despliegue. Separar la plantilla de los valores es lo que permite abrir muchas "sucursales" iguales sin reescribir nada.

---

## 2️⃣ 🧩 ¿Qué fue lo más retador y cómo lo resolví?

El reto de la plantilla con `nindent`. El YAML se veía bien en el archivo, pero al renderizar con `helm template` la indentación del bloque de recursos quedaba corrida y el manifiesto se rompía. Entender que `toYaml ... | nindent N` controla la sangría de un bloque incrustado fue la clave. También me gustó el reto del flujo CLI: desplegar una versión mala a propósito, verla en `helm history` y volver a la buena con `helm rollback`.

---

## 3️⃣ 💻 Comandos y herramientas que practiqué

`helm lint`, `helm template` (para ver el YAML final sin desplegar), `helm install`, `helm upgrade`, `helm history`, `helm rollback` y `helm test`.

---

## 4️⃣ 🚀 Aplicación real y próximos pasos

El flujo de `upgrade`/`rollback` es justo lo que hay que probar: no basta con que la versión buena instale; hay que forzar una mala, confirmar que se puede diagnosticar con `helm history` y revertir. Y `helm test` es un control de calidad que vive dentro del propio chart.

---

<div align="center">
  <sub>☕ Parte de mi Portafolio Profesional de Aprendizaje en <b><a href="https://github.com/edwinbermudez91/Fundamentos-Kubernetes">De Cero a Capitán en Kubernetes — Cloud Native Medellín (CNCF)</a></b></sub>
</div>
