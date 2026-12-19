# Reto 05: helm test con un hook roto

## Qué pasaba

El chart trae una prueba propia: un Pod con la anotación `"helm.sh/hook": test`. `helm install` no lo crea; lo crea `helm test`, que espera su resultado. El Pod usa `busybox` para hacer `wget` al Service.

Instalé el release y corrí la prueba:

```
helm install r5 .
STATUS: deployed

helm test r5 --logs
Last Started:   04:02:08
Last Completed: 04:04:26
Phase:          Failed
POD LOGS: r5-test-connection (wget)
wget: can't connect to remote host (10.96.115.213): Connection timed out
```

La app estaba bien. La rota era la prueba: llamaba a `r5-reto-05-svc:9999`, y el Service solo expone el puerto 80 (`service.port` en `values.yaml`). Tardó más de dos minutos en rendirse.

## Qué cambié

| Archivo | Antes | Después |
| :--- | :--- | :--- |
| `templates/tests/test-connection.yaml` | `...-reto-05-svc:9999` | `...-reto-05-svc:` + `.Values.service.port` |

La prueba ahora lee el mismo valor que usa el Service. Si alguien cambia el puerto en `values.yaml`, la prueba lo sigue sola.

En mi comentario no escribí la expresión con llaves: Helm procesa las llaves dobles aunque estén dentro de un comentario (lo descubrí en el reto 03). En el archivo original, la línea de la pista que traía esa expresión se convertía en un `80` dentro del comentario.

## Cómo lo comprobé

Apliqué el arreglo con `helm upgrade` (revisión 2) y repetí la prueba:

```
helm template r5 .
      args: ["-qO-", "http://r5-reto-05-svc:80"]

helm test r5 --logs
Last Started:   04:06:18
Last Completed: 04:06:27
Phase:          Succeeded
POD LOGS: r5-test-connection (wget)
<la página de bienvenida de nginx>
```

## Lo que aprendí

- `helm test` sirve para comprobar después de instalar que la app de verdad responde.
- Un hook de prueba no se crea con `install` ni con `upgrade`, solo con `helm test`.
- Una prueba también puede estar rota: el fallo no siempre está en la app.
- Que la prueba lea los mismos values que el Service evita que se desalineen.
