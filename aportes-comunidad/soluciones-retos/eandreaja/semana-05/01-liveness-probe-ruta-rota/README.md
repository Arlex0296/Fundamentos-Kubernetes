# Reto 01: liveness probe con ruta rota

## Qué pasaba

El Pod `reto-01-probe` aparecía como `Running` y `1/1`, pero la columna `RESTARTS` no paraba de subir (2 reinicios en el primer minuto). En `kubectl describe pod reto-01-probe` los eventos lo explicaban:

```
Warning  Unhealthy  Liveness probe failed: HTTP probe failed with statuscode: 404
Normal   Killing    Container web failed liveness probe, will be restarted
```

La `livenessProbe` le preguntaba a nginx por `/ruta-inexistente-999`. Nginx estaba bien, pero esa página no existe y responde 404. Para el kubelet eso significa "el contenedor está muerto", así que lo reiniciaba una y otra vez.

También vi que los primeros chequeos daban `connection refused`: con `initialDelaySeconds: 2` la probe llegaba antes de que nginx empezara a escuchar.

## Qué cambié

| Campo | Antes | Después |
| :--- | :--- | :--- |
| `livenessProbe.httpGet.path` | `/ruta-inexistente-999` | `/` |
| `initialDelaySeconds` | `2` | `5` |

El path `/` es la página de bienvenida de nginx y responde 200. Subir el retraso inicial a 5 segundos le da tiempo a nginx de arrancar antes del primer chequeo.

## Cómo lo comprobé

Como los campos de la probe no se pueden cambiar en un Pod que ya existe, borré el Pod y lo volví a crear con el archivo corregido. Después de un minuto:

```
NAME            READY   STATUS    RESTARTS   AGE
reto-01-probe   1/1     Running   0          62s
```

Sin eventos `Unhealthy` ni `Killing`.

## Lo que aprendí

- `Running` no significa sano: hay que mirar `RESTARTS` y los eventos.
- Una liveness probe mal configurada hace más daño que no tenerla, porque reinicia un contenedor que estaba funcionando.
- La probe tiene que apuntar a una ruta que exista y darle a la app tiempo para arrancar.
