# Semana 06 — Helm

## Modelo

```
Chart.yaml (metadatos) + values.yaml (datos) + templates/ (Go templates)
        │
        ▼  helm template / install / upgrade
Manifiestos renderizados ──► API Server ──► release con revisiones (history / rollback)
```

Helm agrega una etapa de **render** antes del `apply`: un error puede estar en los metadatos del chart, en el template, en los values o en los manifiestos que resultan.

## Reto 01 — Chart.yaml inválido

| Evidencia | Diagnóstico |
| --- | --- |
| `helm lint`: `[ERROR] chart type is not valid in apiVersion 'v1'` y `[WARNING] version '1.0' is not a valid SemVerV2` | `apiVersion: v1` (Helm 2) y `version: "1.0"` (no es SemVer) |

**Corrección:** `apiVersion: v2` y `version: 0.1.0`. Verificado con `helm lint` sin errores.

## Reto 02 — Variable inexistente en el template

| Evidencia | Diagnóstico |
| --- | --- |
| Error de render: `nil pointer evaluating interface {}.tag` | `.Values.imagen.tag`; la clave en values.yaml es `image` |

**Corrección:** `.Values.image.tag`.

## Reto 03 — toYaml sin nindent

| Evidencia | Diagnóstico |
| --- | --- |
| `helm template` renderiza `resources:limits:` en una sola línea | `toYaml` devuelve el bloque sin sangría y `{{-` elimina el salto de línea |

**Corrección:** `{{- toYaml .Values.resources | nindent 12 }}`. Verificado con `helm template`: `limits` y `requests` quedan dentro de `resources`.

## Reto 04 — Service desalineado

| Evidencia | Diagnóstico |
| --- | --- |
| Service sin Endpoints y puerto destino cerrado | `selector: app=reto-04-equivocado`; `targetPort: 8080` contra `containerPort: 80` |

**Corrección:** selector `app: reto-04-web` y `service.targetPort: 80` en values.yaml. Verificado: `helm install r4` y EndpointSlice con el Pod en el puerto 80.

## Reto 05 — helm test contra el puerto equivocado

| Evidencia | Diagnóstico |
| --- | --- |
| `helm test` en `Failed`, conexión rechazada en `:9999` | El hook apuntaba a un puerto fijo distinto del que expone el Service |

**Corrección:** el test usa `{{ .Values.service.port }}`, así el puerto sale del mismo valor que usa el Service. Verificado: `helm test r5 --logs` en `Succeeded`, con la página de nginx en el log.

## Reto 06 — install, upgrade, history y rollback

`values-prod.yaml` publicaba `nginx:version-fantasma-999`. Los comandos del ciclo están en [`solucion.sh`](06-helm-cli-upgrade-rollback/solucion.sh) y se ejecutaron en el clúster local: revisión 1 `deployed`, revisión 2 `failed` (`not ready` con la imagen rota), revisión 3 `Rollback to 1` y revisión 4 `deployed` con el tag `alpine` (2/2 READY).
