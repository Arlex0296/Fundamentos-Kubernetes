# Reto 04: Service con selector y puerto desalineados

## Qué pasaba

Instalé el chart roto: el Pod estaba `Running`, pero el Service no tenía a nadie detrás.

```
reto04-reto-04-...   1/1   Running   10.244.0.18
reto04-reto-04-svc   ClusterIP   10.96.38.194   80/TCP
EndpointSlice: ENDPOINTS <unset>
curl al Service: 000  (código 7, no se pudo conectar)
```

Había dos errores, uno encima del otro:

1. El selector del Service buscaba `app: reto-04-equivocado`, y el Pod tiene `app: reto-04-web`. Sin Pods que coincidan, el Service no tiene endpoints.
2. `values.yaml` decía `targetPort: 8080`, pero nginx escucha en el 80. El Service lee ese valor desde values con `.Values.service.targetPort`, así que el número no estaba escrito en `service.yaml`.

## Qué cambié

Elegí un puerto con nombre en vez de solo corregir el número:

| Archivo | Antes | Después |
| :--- | :--- | :--- |
| `templates/service.yaml` | `app: reto-04-equivocado` | `app: reto-04-web` |
| `templates/deployment.yaml` | `- containerPort: 80` | `- name: http` y `containerPort: 80` |
| `values.yaml` | `targetPort: 8080` | `targetPort: http` |

El Deployment le pone el nombre `http` al puerto 80 del contenedor, y el Service apunta a ese nombre, no a un número. Si mañana nginx cambia de puerto, solo hay que cambiar el `containerPort` y el Service lo sigue solo. El valor sigue en `values.yaml`, así que se puede configurar sin tocar las plantillas.

## Cómo lo comprobé

Apliqué el arreglo con `helm upgrade` sobre el mismo release (quedó en la revisión 2):

```
helm lint .
1 chart(s) linted, 0 chart(s) failed

helm template prueba .
    - port: 80
      targetPort: http
            - name: http
              containerPort: 80

EndpointSlice: PORTS 80   ENDPOINTS 10.244.0.119
curl al Service: 200
```

El script `verificar-reto.sh` del curso también lo marca como `OK`.

## Lo que aprendí

- Un Service sin endpoints casi siempre es un selector que no coincide con las etiquetas de los Pods.
- En un chart, un valor puede no estar en la plantilla: hay que seguirlo hasta `values.yaml`.
- `targetPort` acepta el nombre de un puerto, y eso desacopla el Service del número real.
- `helm upgrade` cambia un release existente y suma una revisión; no hace falta desinstalar.
