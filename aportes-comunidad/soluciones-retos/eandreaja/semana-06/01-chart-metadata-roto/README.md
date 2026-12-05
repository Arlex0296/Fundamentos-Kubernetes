# Reto 01: Chart.yaml con metadatos rotos

## Qué pasaba

`helm lint` rechazaba el chart:

```
[ERROR]   Chart.yaml: chart type is not valid in apiVersion 'v1'. It is valid in apiVersion 'v2'
[WARNING] Chart.yaml: version '1.0' is not a valid SemVerV2
Error: 1 chart(s) linted, 1 chart(s) failed
```

`Chart.yaml` es la ficha del paquete. Tenía dos problemas:

1. `apiVersion: v1` es el formato de los charts de Helm 2, que no admite el campo `type: application`. Desde Helm 3 los charts usan `apiVersion: v2`.
2. `version: "1.0"` no es SemVer: Helm pide tres números, `MAYOR.MENOR.PARCHE`.

Con mi Helm (v4.3.2) la versión mala sale solo como `WARNING`, pero sigue siendo inválida y el validador del curso la rechaza.

## Qué cambié

| Campo | Antes | Después |
| :--- | :--- | :--- |
| `apiVersion` | `v1` | `v2` |
| `version` | `"1.0"` | `"1.0.0"` |

`appVersion` no lo toqué: es la versión de la app que va dentro del chart, no la del chart, y `"1.0.0"` ya era válido.

## Cómo lo comprobé

```
helm lint .
1 chart(s) linted, 0 chart(s) failed

helm install reto01 .
STATUS: deployed
CHART: reto-01-chart-1.0.0   APP VERSION: 1.0.0

reto01-reto-01-...   1/1   Running   0
```

## Lo que aprendí

- `helm lint` revisa el chart sin instalar nada: es el primer paso antes de un `install`.
- `version` (del chart) y `appVersion` (de la app) son independientes.
- Que algo salga como `WARNING` en mi versión de Helm no significa que sea correcto.
