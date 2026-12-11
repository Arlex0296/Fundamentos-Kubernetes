# 📔 Bitácora de Navegación — Semana 06

## 🧭 Resumen de la Semana
* **Tripulante:** `@aiops88`
* **Módulo:** `Semana 06 — ⎈ Helm`
* **Fecha:** `2026-12-10`
* **Resultado:** 6/6 retos resueltos. Charts verificados con `helm lint` y `helm template`; retos 04, 05 y 06 ejecutados en el clúster local con Helm v4.3.3.

---

## 1️⃣ 🧩 Diagnóstico y resolución

Helm agrega una etapa antes del API Server: el chart se valida y se renderiza en la máquina del cliente. El diagnóstico empieza por ubicar en qué etapa falla:

| Etapa | Qué se valida | Retos |
| :--- | :--- | :--- |
| Carga del chart | `Chart.yaml`: `apiVersion: v2`, `version` en SemVer | 01 |
| Render de templates | Que cada `.Values.x` exista y que la salida sea YAML válido | 02, 03 |
| Kubernetes | Que los objetos resultantes se conecten entre sí | 04 |
| Hooks (`helm test`) | Que la aplicación responda desde dentro del clúster | 05 |
| Release | Revisiones, upgrades fallidos y rollback | 06 |

| Reto | Causa raíz | Corrección aplicada |
| :---: | :--- | :--- |
| 01 | `apiVersion: v1` y `version: "1.0"` | `v2`, `0.1.0` |
| 02 | `.Values.imagen.tag`; la clave es `image` | `.Values.image.tag` |
| 03 | `toYaml` sin sangría dentro de `resources` | `\| nindent 12` |
| 04 | Selector `reto-04-equivocado` y `targetPort: 8080` | `app: reto-04-web`, `targetPort: 80` |
| 05 | Test hook contra `:9999` | `{{ .Values.service.port }}` |
| 06 | `values-prod.yaml` con un tag inexistente | Rollback a la revisión 1 y tag `alpine` |

**Retos 02 y 03: los errores de template son errores de texto.** Helm no entiende YAML al renderizar: concatena texto. Una clave inexistente en `.Values` produce `nil` y el acceso `.tag` sobre `nil` corta el render. `toYaml` devuelve el bloque sin sangría y `{{-` elimina el salto de línea previo: sin `nindent 12`, `requests` y `limits` quedan pegados a `resources:` en la misma línea o fuera de su nivel. `nindent` agrega el salto de línea y la sangría exacta.

**Reto 04: Helm no valida la coherencia entre objetos.** El chart se renderiza e instala sin errores aunque el selector y el `targetPort` estén desalineados. Es el mismo caso de la semana 03, ahora con el valor en `values.yaml`.

**Reto 05: `helm test` como verificación funcional.** Un Pod con la anotación `helm.sh/hook: test` corre bajo demanda con `helm test <release>`. Derivar el puerto de `.Values.service.port` evita que el test y el Service diverjan.

**Reto 06: el release tiene historia propia.** Cada `install`, `upgrade` y `rollback` crea una revisión. En la práctica: revisión 1 `deployed`; revisión 2 `failed`, porque `upgrade --wait` detectó que el Deployment no quedaba listo con la imagen inexistente; `helm rollback r6 1` creó la revisión 3 con la configuración de la 1, sin borrar la 2; y la revisión 4, con el tag corregido, quedó `deployed` con 2/2 réplicas. Es el equivalente de `kubectl rollout undo` (semana 02), pero abarca todos los objetos del chart y no solo un Deployment.

---

## 2️⃣ 💻 Comandos y herramientas utilizados

```bash
helm lint <chart>                          # Chart.yaml y templates
helm template <release> <chart>            # render local, sin clúster
helm install <release> <chart>
helm upgrade <release> <chart> -f values-prod.yaml --wait --timeout 60s
helm history <release>
helm rollback <release> <revisión>
helm test <release> --logs
```

---

## 3️⃣ 🚀 Aplicación en Kubernetes y producción

- **CI del chart:** `helm lint` y `helm template | kubeconform` en cada PR detectan los retos 01–03 sin un clúster.
- **Upgrades atómicos:** `helm upgrade --atomic --wait` revierte solo si los recursos no quedan listos, en lugar de dejar un release en `failed`.
- **Tests post-deploy:** `helm test` como compuerta del pipeline después de cada upgrade.
- **Values por entorno:** un `values.yaml` base y archivos por entorno (`values-prod.yaml`) revisados en PR; tags de imagen fijos, nunca `latest`.
- **Valores obligatorios:** `{{ required "image.tag es obligatorio" .Values.image.tag }}` convierte una clave mal escrita en un mensaje claro en lugar de un `nil pointer`.

---

<div align="center">
  <sub>☕ Parte de mi Portafolio Profesional de Aprendizaje en <b><a href="https://github.com/edwinbermudez91/Fundamentos-Kubernetes">De Cero a Capitán en Kubernetes — Cloud Native Medellín (CNCF)</a></b></sub>
</div>
