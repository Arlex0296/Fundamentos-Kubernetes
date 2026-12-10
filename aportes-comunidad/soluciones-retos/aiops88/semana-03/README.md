# Semana 03 — Redes en K8s: Services y Gateway API

## Modelo

```
cliente ──► Service (ClusterIP estable) ──selector──► EndpointSlice [IPs de Pods] ──targetPort──► contenedor
Gateway ──► HTTPRoute (parentRefs) ──backendRefs──► Service:port
```

Un Service da una dirección estable a un conjunto cambiante de Pods. El selector determina qué Pods forman parte de los Endpoints, y `targetPort` determina a qué puerto del contenedor llega el tráfico.

## Reto 01 — Service sin Endpoints

| Evidencia | Diagnóstico |
| --- | --- |
| `Endpoints: <none>` | `selector: app=barra-equivocada` no coincide con ningún Pod (`app=kubecafe-barra`) |

**Corrección:** selector alineado a las labels del template. A diferencia del selector de un Deployment, el de un Service no se valida contra nada: el API Server lo acepta y el error solo aparece como Endpoints vacíos. Verificado: EndpointSlice con 2 IPs y `curl http://barra-svc` → 200.

## Reto 02 — targetPort incorrecto

| Evidencia | Diagnóstico |
| --- | --- |
| Endpoints presentes, conexión rechazada | `targetPort: 9090` contra `containerPort: 80` |

**Corrección:** `targetPort: 80`. Los Endpoints solo confirman que el selector encontró Pods; no verifican que haya un proceso escuchando en el puerto destino. Verificado con `curl http://caja-svc` → 200.

## Reto 03 — NodePort fuera de rango

| Evidencia | Diagnóstico |
| --- | --- |
| Rechazo en `apply`: `provided port is not in the valid range` | `nodePort: 8080` fuera del rango `30000-32767` |

**Corrección:** `nodePort: 30090`. Verificado con `kubectl get svc vitrina-svc` → `80:30090/TCP`.

## Reto 04 — HTTPRoute desconectado

| Evidencia | Diagnóstico |
| --- | --- |
| Ruta sin aceptar (`Accepted: False`) | `parentRefs` a `gateway-fantasma`, inexistente |
| Backend sin resolver | `backendRefs` a `cocina-svc:8080`; el Service expone `80` |

**Corrección:** `parentRefs: kubecafe-gateway` y `backendRefs: cocina-svc:80`. Validado de forma estática con `scripts/verificar-reto.sh`: el clúster local no tiene instalados los CRDs de Gateway API, por lo que la ruta no se aplicó.
