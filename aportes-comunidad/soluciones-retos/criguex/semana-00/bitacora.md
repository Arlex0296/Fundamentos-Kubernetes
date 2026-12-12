# 📔 Bitácora de Aprendizaje — 🐳 Semana 00: Fundamentos de Docker (De Código a Contenedor)

> ⛵ **Tripulante:** [`@criguex`](https://github.com/criguex)  
> 🗓️ **Fecha de registro:** `2026-12-03`  
> 🎓 **Portafolio Principal:** [⬅️ Volver a mi Portafolio Profesional K8s](../README.md)

---

## 1️⃣ 💡 ¿Qué aprendí esta semana?

Una imagen solo es tan buena como lo que corre adentro. Varios de los retos no se veían en el build, sino en tiempo de ejecución: el proceso principal (PID 1) no puede irse a segundo plano o el contenedor muere, y escuchar en 127.0.0.1 deja fuera todo el tráfico que Docker reenvía por el mapeo de puertos.

---

## 2️⃣ 🧩 ¿Qué fue lo más retador y cómo lo resolví?

El reto 5 (puerto y host desalineado). El síntoma era &#96;Connection refused&#96; / &#96;Empty reply&#96; con el contenedor en estado &#96;Up&#96;. La causa era doble: la app escuchaba en &#96;127.0.0.1:5000&#96; mientras Docker mapeaba &#96;8080:8080&#96;. Lo confirmé levantando el contenedor y midiendo con &#96;curl&#96; desde el host (código &#96;000&#96;), y lo arreglé con &#96;HOST = &quot;0.0.0.0&quot;&#96; y el puerto alineado. También me llevó un rato ver que el reto 4 necesitaba dos capas independientes (&#96;.dockerignore&#96; más copiar solo &#96;app.py&#96;), porque con cualquiera de las dos el &#96;.env&#96; dejaba de filtrarse.

---

## 3️⃣ 💻 Comandos y herramientas que practiqué

```bash
- `docker ps -a`: contenedores detenidos y su código de salida
- `docker logs `: el error real del proceso
- `docker run --rm  id -u`: comprobar que no corre como root
- `docker run --rm  cat .env`: verificar que el secreto no quedó en la imagen
- `docker history `: revisar las capas
- `curl -w &#39;%{http_code}&#39; http://localhost:`: probar el puerto publicado
```

---

## 4️⃣ 🚀 Aplicación real y próximos pasos

Armé un arnés que por cada reto corre tres pruebas: la negativa (el archivo roto debe fallar la aserción, para demostrar que la prueba detecta el defecto), la positiva (el arreglo pasa) y una mutante (reintroduzco el defecto y la prueba lo vuelve a detectar). Es el mismo patrón que uso para validar suites de pruebas: si una prueba no falla cuando debe, no sirve. El arnés y la evidencia están en https://github.com/criguex/kubecafe-qa

---

<div align="center">
  <sub>🏔️☕ Bitácora registrada en <b><a href="https://github.com/edwinbermudez91/Fundamentos-Kubernetes">De Cero a Capitán en Kubernetes — Cloud Native Medellín (CNCF)</a></b></sub>
</div>
