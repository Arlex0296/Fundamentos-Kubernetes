# 📔 Bitácora de Navegación — Semana 03

## 🧭 Resumen de la Semana
* **Tripulante:** `@aiops88`
* **Módulo:** `Semana 03 — 🌐 Redes en K8s: Services y Gateway API`
* **Fecha:** `2026-12-10`
* **Resultado:** 4/4 retos resueltos. Retos 01–03 verificados en el clúster local; reto 04 validado de forma estática porque el clúster no tiene los CRDs de Gateway API.

---

## 1️⃣ 🧩 Diagnóstico y resolución

El tráfico hacia una aplicación atraviesa varias referencias, y cada una puede romperse por separado. El diagnóstico consiste en ubicar en cuál se corta:

```
Gateway ──parentRefs──► HTTPRoute ──backendRefs──► Service:port ──selector──► EndpointSlice ──targetPort──► contenedor
                         (reto 04)                  (reto 03)       (reto 01)                    (reto 02)
```

| Reto | Estado observado | Referencia rota | Causa raíz | Corrección aplicada |
| :---: | :--- | :--- | :--- | :--- |
| 01 | Service creado, `Endpoints: <none>` | selector → Pods | `app: barra-equivocada` no coincide con `app: kubecafe-barra` | Selector alineado a las labels |
| 02 | Endpoints presentes, conexión rechazada | targetPort → contenedor | `targetPort: 9090`, nginx escucha en `80` | `targetPort: 80` |
| 03 | Rechazo en `apply` | Validación del API Server | `nodePort: 8080` fuera de `30000-32767` | `nodePort: 30090` |
| 04 | Ruta no aceptada | HTTPRoute → Gateway y Service | `parentRefs: gateway-fantasma`; `backendRefs` a puerto `8080` | `kubecafe-gateway`, puerto `80` |

**Fallas silenciosas frente a rechazos.** Los retos 01 y 02 se aplican sin errores: un selector que no coincide con nada o un `targetPort` cerrado son configuraciones válidas para el API Server. Solo el reto 03 viola una regla de validación (rango de NodePort). En la semana 02, el selector de un Deployment se valida contra su propio template; el de un Service apunta a Pods que pueden no existir todavía, y por eso no se valida.

**Endpoints no implica conectividad.** El reto 02 tenía Endpoints poblados: el selector encontró el Pod, pero nada escuchaba en el puerto destino. La verificación real fue una petición HTTP desde dentro del clúster (`curl http://caja-svc` → 200).

**Gateway API por referencias.** Un HTTPRoute se adjunta a un Gateway por nombre (`parentRefs`) y reenvía a un Service por nombre y puerto (`backendRefs`). Ninguna referencia se valida al crear el objeto; el resultado se informa en las condiciones `Accepted` y `ResolvedRefs` del status.

---

## 2️⃣ 💻 Comandos y herramientas utilizados

```bash
kubectl get svc,endpointslices                      # IP del Service y destinos reales
kubectl get endpointslices -l kubernetes.io/service-name=<svc>
kubectl describe svc <svc>                          # Selector, Port, TargetPort
kubectl get pods --show-labels                      # comparar labels contra el selector
kubectl run curl-test --rm -i --restart=Never --image=curlimages/curl -- curl http://<svc>
kubectl describe httproute <ruta>                   # condiciones Accepted / ResolvedRefs
```

---

## 3️⃣ 🚀 Aplicación en Kubernetes y producción

- **Puertos con nombre:** declarar `ports[].name` en el contenedor y usar `targetPort: http` en el Service desacopla el Service del número de puerto.
- **Readiness probes:** solo los Pods listos entran en los EndpointSlices; sin probe, un Pod recibe tráfico apenas arranca.
- **NodePort en producción:** su uso es limitado. Un LoadBalancer o un Gateway centraliza la entrada y el TLS.
- **Monitoreo de rutas:** alertar sobre HTTPRoutes con `Accepted` o `ResolvedRefs` en `False`. Son errores que no aparecen al hacer `apply`.

---

<div align="center">
  <sub>☕ Parte de mi Portafolio Profesional de Aprendizaje en <b><a href="https://github.com/edwinbermudez91/Fundamentos-Kubernetes">De Cero a Capitán en Kubernetes — Cloud Native Medellín (CNCF)</a></b></sub>
</div>
