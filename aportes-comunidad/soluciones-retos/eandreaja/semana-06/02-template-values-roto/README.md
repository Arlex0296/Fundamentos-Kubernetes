# Reto 02: el template pide un valor que no existe

## Qué pasaba

`helm lint` (y también `helm template`) fallaba:

```
[ERROR] templates/: reto-02-chart/templates/deployment.yaml:19:59
  executing "reto-02-chart/templates/deployment.yaml" at <.Values.imagen.tag>:
    nil pointer evaluating interface {}.tag
```

Lo que va entre `{{ }}` es un hueco que Helm rellena con los datos de `values.yaml`. La línea 19 armaba la imagen con `.Values.image.repository` y `.Values.imagen.tag`. En `values.yaml` la clave se llama `image`, así que `.Values.imagen` no existe (`nil`), y a la nada no se le puede pedir `.tag`. El error dice exactamente la línea y la columna.

## Qué cambié

| Archivo | Antes | Después |
| :--- | :--- | :--- |
| `templates/deployment.yaml` | `{{ .Values.imagen.tag }}` | `{{ .Values.image.tag }}` |

Corregí el template y no `values.yaml`, porque los values son lo que configura quien usa el chart: el template tiene que seguirlos a ellos.

## Cómo lo comprobé

```
helm lint .
1 chart(s) linted, 0 chart(s) failed

helm template prueba . | grep image:
          image: "nginx:alpine"

helm install reto02 .
STATUS: deployed

reto02-reto-02-...   READY true   IMAGE nginx:alpine   RESTARTS 0
```

## Lo que aprendí

- `helm template` muestra el YAML final sin instalarlo: sirve para ver qué valor quedó en cada hueco.
- `nil pointer` en Helm casi siempre es una clave de `values.yaml` mal escrita o que no existe.
- El error trae línea y columna: hay que leerlo completo antes de buscar a ciegas.
