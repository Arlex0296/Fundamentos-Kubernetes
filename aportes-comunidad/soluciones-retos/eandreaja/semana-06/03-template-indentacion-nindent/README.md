# Reto 03: indentación con toYaml y nindent

## Qué pasaba

`helm lint` decía `0 chart(s) failed` (solo un `WARNING` raro sobre un nombre vacío), pero la instalación fallaba:

```
Error: INSTALLATION FAILED: unable to build kubernetes objects from release manifest:
error validating "": error validating data: [apiVersion not set, kind not set]
```

`helm template` mostraba por qué: el bloque de recursos salía pegado y sin sangría.

```yaml
          resources:limits:
  cpu: 100m
  memory: 64Mi
requests:
```

`toYaml .Values.resources` convierte el bloque de `values.yaml` en texto YAML, pero lo escribe pegado al margen. El guion de apertura de la plantilla borra el salto de línea anterior, así que `limits:` quedaba pegado a `resources:` y lo demás quedaba fuera del contenedor.

## Qué cambié

| Archivo | Antes | Después |
| :--- | :--- | :--- |
| `templates/deployment.yaml` | `toYaml .Values.resources` | `toYaml .Values.resources \| nindent 12` |

`nindent 12` agrega un salto de línea y 12 espacios delante de cada línea. Son 12 porque `resources:` está en la columna 10 y sus hijos van dos espacios más adentro.

## Un segundo problema escondido en el comentario

Helm procesa las llaves dobles aunque estén dentro de un comentario `#`. El comentario de la pista del archivo original traía la expresión de `toYaml` entre llaves, y Helm la ejecutaba: el bloque de recursos aparecía en la línea 2, rompía el comentario y dejaba `limits:` antes del `apiVersion`. Eso explica el `apiVersion not set`. Lo comprobé con `helm template` sobre el original:

```yaml
# Pista: Agrega '| nindent 12' dentro de limits:
  cpu: 100m
  memory: 64Mi
```

Me pasó lo mismo al escribir mi propio comentario: puse el guion con llaves como texto y `helm lint` falló con `parse error at (reto-03-chart/templates/deployment.yaml:2): "-"`. Por eso mi comentario explica la solución sin escribir llaves.

## Cómo lo comprobé

```
helm lint .
1 chart(s) linted, 0 chart(s) failed      (ya sin el WARNING)

helm template prueba .
          resources:
            limits:
              cpu: 100m
              memory: 64Mi
            requests:
              cpu: 25m
              memory: 32Mi

helm install reto03 .
STATUS: deployed
resources={"limits":{"cpu":"100m","memory":"64Mi"},"requests":{"cpu":"25m","memory":"32Mi"}}
```

## Lo que aprendí

- `helm lint` no atrapa todos los errores de indentación: hay que mirar `helm template`.
- `nindent` pone salto de línea y sangría; `indent` solo pone sangría.
- En un template de Helm, las llaves dobles se ejecutan también dentro de los comentarios.
