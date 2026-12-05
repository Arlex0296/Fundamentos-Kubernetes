# Reto 03: securityContext con runAsNonRoot y una imagen que corre como root

## Qué pasaba

El Pod `reto-03-nonroot` se quedaba en `CreateContainerConfigError` con 0 reinicios:

```
reto-03-nonroot   0/1   CreateContainerConfigError   0   16s
container has runAsNonRoot and image will run as root
```

El Pod tiene `runAsNonRoot: true` en su `securityContext`. Esa regla no cambia el usuario: solo verifica, antes de crear el contenedor, que no vaya a correr como root. `nginx:alpine` arranca como root (UID 0), así que el kubelet se negó a crearlo. Por eso no hay reinicios: el contenedor nunca llegó a existir.

## Qué cambié

| Campo | Antes | Después |
| :--- | :--- | :--- |
| `image` | `nginx:alpine` | `nginxinc/nginx-unprivileged:alpine` |
| `containerPort` | `80` | `8080` |

Mantuve `runAsNonRoot: true`. Quitarla habría hecho arrancar el Pod, pero apagando la protección en vez de arreglar el problema. `nginx-unprivileged` es nginx preparado para correr sin root, y por eso escucha en el 8080: los puertos menores de 1024 tradicionalmente piden root.

## Cómo lo comprobé

Borré el Pod y lo volví a crear con el archivo corregido:

```
reto-03-nonroot   1/1   Running   0   2s

kubectl exec reto-03-nonroot -- id
uid=101(nginx) gid=101(nginx) groups=101(nginx)
```

Una petición desde el nodo al puerto 8080 del Pod respondió `HTTP 200`.

## Lo que aprendí

- `runAsNonRoot` es una verificación, no un cambio de usuario.
- `CreateContainerConfigError` con 0 reinicios indica que el contenedor no llegó a crearse; el problema está en la configuración, no en la app.
- Para correr sin root no basta con poner un usuario: la imagen tiene que estar preparada (permisos de carpetas y puerto alto). Lo probé con un Pod temporal de `nginx:alpine` y `runAsUser: 10001`, y terminó en `Error` con `mkdir() "/var/cache/nginx/client_temp" failed (13: Permission denied)`.
