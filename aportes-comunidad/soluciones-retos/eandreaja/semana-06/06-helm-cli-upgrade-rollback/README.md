# Reto 06: upgrade, history y rollback con Helm

La misión original del reto está en `semana-06-helm/2.reto-roto/06-helm-cli-upgrade-rollback/README.md`. Aquí cuento cómo lo resolví.

## Qué pasaba

Helm guarda cada cambio de un release como una revisión numerada. El reto propone instalar una versión estable, romperla con `values-prod.yaml` y recuperarla con un rollback.

`values-prod.yaml` pedía el tag `nginx:version-fantasma-999`, que no existe. Después del `helm upgrade` con ese archivo:

```
r6-reto-06-54d59f868c-...   false   ImagePullBackOff   nginx:version-fantasma-999
r6-reto-06-5894db4d94-...   true    <none>             nginx:alpine
r6-reto-06-5894db4d94-...   true    <none>             nginx:alpine
```

El Pod nuevo no pudo descargar la imagen. Los Pods viejos siguieron atendiendo gracias al rolling update, así que no hubo caída. Aun así, `helm history` mostraba la revisión 2 como `deployed`: sin `--wait`, Helm da el upgrade por bueno apenas Kubernetes acepta los objetos, sin esperar a que los Pods arranquen.

## Qué hice

```
helm history r6
REVISION  STATUS      DESCRIPTION
1         superseded  Install complete
2         deployed    Upgrade complete

helm rollback r6 1
Rollback was a success! Happy Helming!

REVISION  STATUS      DESCRIPTION
1         superseded  Install complete
2         superseded  Upgrade complete
3         deployed    Rollback to 1
```

El rollback no borra la revisión 2: crea una revisión 3 con el contenido de la 1, como un `git revert`. Después corregí el archivo y volví a desplegar producción.

## Qué cambié

| Archivo | Antes | Después |
| :--- | :--- | :--- |
| `values-prod.yaml` | `tag: version-fantasma-999` | `tag: alpine` |
| `solucion.sh` | solo comentarios | la secuencia completa de comandos |

Como `values-prod.yaml` ya quedó corregido, en `solucion.sh` reproduzco el fallo con `--set image.tag=version-fantasma-999`, que pisa el valor del archivo solo en ese comando.

## Cómo lo comprobé

Desinstalé el release y corrí `solucion.sh` completo desde cero. Terminó con código 0 y este historial:

```
REVISION  STATUS      DESCRIPTION
1         superseded  Install complete
2         superseded  Upgrade complete
3         superseded  Rollback to 1
4         deployed    Upgrade complete

r6-reto-06-...   1/1   Running
r6-reto-06-...   1/1   Running
```

La revisión 4 es producción: 2 réplicas de `nginx:alpine`.

## Lo que aprendí

- Cada `install`, `upgrade` y `rollback` suma una revisión; `helm history` es la auditoría.
- `helm rollback` vuelve a una revisión anterior creando una nueva.
- `deployed` en Helm no garantiza que los Pods estén sanos; con `--wait` Helm espera a que lo estén.
- `--set` pisa un valor de `values.yaml` o de `-f` solo para ese comando.
