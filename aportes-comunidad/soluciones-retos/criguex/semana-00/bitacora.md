# 📔 Bitácora de Aprendizaje — 🐳 Semana 00: Fundamentos de Docker (De Código a Contenedor)

> ⛵ **Tripulante:** [`@criguex`](https://github.com/criguex)  
> 🗓️ **Fecha de registro:** `2026-12-03`  
> 🎓 **Portafolio Principal:** [⬅️ Volver a mi Portafolio Profesional K8s](../README.md)

---

## 1️⃣ 💡 ¿Qué aprendí esta semana?

Una imagen solo es tan buena como lo que corre adentro. Varios de los retos no se veían en el build, sino en tiempo de ejecución: el proceso principal (PID 1) no puede irse a segundo plano o el contenedor muere, y escuchar en 127.0.0.1 deja fuera todo el tráfico que Docker reenvía por el mapeo de puertos.

---

## 2️⃣ 🧩 ¿Qué fue lo más retador y cómo lo resolví?

El reto 5 (puerto y host desalineado). El síntoma era `Connection refused` / `Empty reply` con el contenedor en estado `Up`. La causa era doble: la app escuchaba en `127.0.0.1:5000` mientras Docker mapeaba `8080:8080`. Lo confirmé levantando el contenedor y midiendo con `curl` desde el host (código `000`), y lo arreglé con `HOST = "0.0.0.0"` y el puerto alineado. También me llevó un rato ver que el reto 4 necesitaba dos capas independientes (`.dockerignore` más copiar solo `app.py`), porque con cualquiera de las dos el `.env` dejaba de filtrarse.

---

## 3️⃣ 💻 Comandos y herramientas que practiqué

`docker ps -a` para ver contenedores detenidos y su código de salida, `docker logs` para leer el error real, `docker run --rm <img> id -u` para comprobar que no corre como root, `docker run --rm <img> cat .env` para verificar que el secreto no quedó en la imagen, `docker history` para mirar las capas y `curl` contra el puerto publicado.

---

## 4️⃣ 🚀 Aplicación real y próximos pasos

Armé un arnés que por cada reto corre tres pruebas: la negativa (el archivo roto debe fallar la aserción, para demostrar que la prueba detecta el defecto), la positiva (el arreglo pasa) y una mutante (reintroduzco el defecto y la prueba lo vuelve a detectar). Es el mismo patrón que uso para validar suites de pruebas: si una prueba no falla cuando debe, no sirve.

---

<div align="center">
  <sub>☕ Parte de mi Portafolio Profesional de Aprendizaje en <b><a href="https://github.com/edwinbermudez91/Fundamentos-Kubernetes">De Cero a Capitán en Kubernetes — Cloud Native Medellín (CNCF)</a></b></sub>
</div>
