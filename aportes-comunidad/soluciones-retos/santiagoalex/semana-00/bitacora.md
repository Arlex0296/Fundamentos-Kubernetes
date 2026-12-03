# 📔 Bitácora de Aprendizaje — 🐳 Semana 00: Fundamentos de Docker (De Código a Contenedor)


---

## 🧭 Resumen de la Semana
* **Tripulante:** `@santiagoalex`
* **Módulo:** `Semana 00 — Fundamentos de Docker (De Código a Contenedor)`
* **Fecha:** `2026-12-03`

---

## 1️⃣ 💡 ¿Qué aprendí esta semana?
*(Escribe de 1 a 3 conceptos clave que aprendiste o que ahora comprendes con claridad)*

- Lo importante que es tener el puerto por donde los servidores escuchan 
- Los roles de usuarios deben ser una necesidad en cada creacion de contenedor
- Las archivos que deben ser ignorados en el .dockerignore son siempre importantes a revisar

---

## 2️⃣ 🧩 ¿Qué fue lo más retador y cómo lo resolví?
*(Cuéntanos qué "Reto Roto" o error te puso a investigar y cómo encontraste la causa raíz)*

Lo mas retador fue el no haber eliminado imagenes corriendo en el mismo puerto  8080 y que en los proximos retos me generaba el error, aprendi mucho de rm -f y ps -a

---

## 3️⃣ 💻 Comandos y herramientas que practiqué
*(Comandos de Docker, `kubectl`, Kind o de terminal que usaste para inspeccionar y reparar el clúster)*

```bash
# Ejemplo:
docker image ls -a
docker rm
docker rm -f
docker build -t tag_img .
docker ps -a
```

---

## 4️⃣ 🚀 Aplicación real y próximos pasos
Cuando se crean varios contenedores tener mucho cuidado en sus puertos y de donde alimentan su imagen pues los archivos y puertos de sincronizacion en redes es todo un mundi

- 

---

<div align="center">
  <sub>☕ Parte de mi Portafolio Profesional de Aprendizaje en <b><a href="https://github.com/edwinbermudez91/Fundamentos-Kubernetes">De Cero a Capitán en Kubernetes — Cloud Native Medellín (CNCF)</a></b></sub>
</div>

