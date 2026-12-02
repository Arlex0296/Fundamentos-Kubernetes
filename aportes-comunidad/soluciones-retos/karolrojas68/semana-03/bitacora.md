# 📔 Bitácora de Aprendizaje — 🌐 Semana 03: Redes en Kubernetes (Services y Gateway API)

> ⛵ **Tripulante:** [`@karolrojas68`](https://github.com/karolrojas68)  
> 🗓️ **Fecha de registro:** `2026-12-02`  
> 🎓 **Portafolio Principal:** [⬅️ Volver a mi Portafolio Profesional K8s](../README.md)

---

## 1️⃣ 💡 ¿Qué aprendí esta semana?

Aprendí la diferencia fundamental entre cómo opera un Service (ClusterIP y NodePort) para exponer cargas de trabajo internas y externas, y como la nueva especificación de Gateway API (HTTPRoute) desacopla la infraestructura de red de las reglas de enrutamiento a nivel de aplicación (L7).

---

## 2️⃣ 🧩 ¿Qué fue lo más retador y cómo lo resolví?

Lo más retador fue diagnosticar el **Reto 04**, donde HTTPRoute no enrutaba tráfico al estar desconectado por parentRefs a un gateway-fantasma y apuntar a un puerto incorrecto de backend. Además, identifiqué que el API Server rechazaba el manifiesto con resource mapping not found debido a la falta de los CRDs de Gateway API (gateway.networking.k8s.io/v1), lo cual resolví instalando los manifiestos estándar de la especificación antes de conectar la ruta a kubecafe-gateway y cocina-svc:80.

---

## 3️⃣ 💻 Comandos y herramientas que practiqué

```bash
ROTO 01-service-selector-roto

consultar los endpoints

<img width="859" height="189" alt="image" src="https://github.com/user-attachments/assets/31c90dfc-1986-4b63-8b1d-824b63f4e29a" />


Se corrige la etiqueta dentro de spec.selector del Service para que sea app: kubecafe-barra

<img width="829" height="228" alt="image" src="https://github.com/user-attachments/assets/28689b92-ee14-4041-8155-efa6a6d38090" />


Se válida corrección: Endpoint corregido.

<!-- Failed to upload "image.png" -->

- **Causa raíz:** El Service `barra-svc` buscaba Pods con la etiqueta `app: barra-equivocada`, pero el Deployment etiquetaba sus Pods como `app: kubecafe-barra`. Al no existir coincidencia (mismatch), Kubernetes no asociaba ningún Pod al Service, dejando el objeto `Endpoints` como `<none>` y haciendo fallar cualquier petición por timeout.
- **Solución:** Se corrigió el `spec.selector` del Service alineándolo exactamente con `spec.template.metadata.labels` del Deployment (`app: kubecafe-barra`).
- **Aprendizaje:** Un Service descubre Pods dinámicamente mediante emparejamiento de etiquetas (*labels & selectors*). Si el selector no coincide exactamente con las etiquetas del Pod, el Service no creará las rutas hacia sus IP en los Endpoints.

ROTO 02-service-targetport-incorrecto

Validación: Al no haber ningún proceso escuchando en el puerto 9090 dentro del contenedor, el Service registra la IP del Pod en sus Endpoints, pero la conexión es rechazada inmediatamente (Connection Refused) porque debería ser a 80

<img width="458" height="163" alt="image" src="https://github.com/user-attachments/assets/d37bb47b-0fa0-49c8-aad7-e1a0b4e02d40" />

Se aplica corrección en el targetPort: 80

<img width="371" height="86" alt="image" src="https://github.com/user-attachments/assets/2a3ce376-6d81-4cd9-a183-f3c92033e550" />

<img width="466" height="106" alt="image" src="https://github.com/user-attachments/assets/37725bfc-02ba-49e6-a973-3404efa78407" />



- **Causa raíz:** El Service `caja-svc` tenía `targetPort: 9090`, pero el Pod exponía su proceso Nginx en el puerto 80 (`containerPort: 80`). Al no haber nada escuchando en el puerto 9090 dentro del contenedor, las peticiones fallaban con `Connection Refused`.
- **Solución:** Se igualó el `targetPort` del Service al `containerPort` del Pod (puerto `80`).
- **Aprendizaje:** El `port` del Service define la entrada de la IP virtual dentro del clúster, mientras que el `targetPort` mapea el puerto exacto en el que la aplicación escucha dentro del Pod.

ROTO 03-nodeport-fuera-de-rango

Validación del error:

"The Service "vitrina-svc" is invalid: spec.ports[0].nodePort: Invalid value: 8080: provided port is not in the valid range. The range of valid ports is 30000-32767"
<img width="495" height="49" alt="image" src="https://github.com/user-attachments/assets/936e5aca-3142-49bd-a965-b93f5b53f94e" />


Se corrige el nodePort:

<img width="404" height="140" alt="image" src="https://github.com/user-attachments/assets/72f37089-12f2-4632-b269-e32cbb6d0de8" />

<img width="446" height="80" alt="image" src="https://github.com/user-attachments/assets/b8f55254-b716-4a5e-be16-1edc32027839" />


- **Causa raíz:** El Service `vitrina-svc` declaraba `nodePort: 8080`. El API Server rechaza la creación porque Kubernetes reserva exclusivamente el rango `30000-32767` para servicios de tipo NodePort.
- **Solución:** Se cambió el valor de `nodePort` a `30090` y se corrigió la sangría YAML.
- **Aprendizaje:** Los puertos de nodo (`NodePort`) exponen servicios al exterior del clúster mapeando un puerto de la máquina host hacia el puerto interno del Service. Para mantener aislamiento y evitar colisiones con procesos del sistema operativo, están acotados por estándar al rango `30000` al `32767`.


ROTO 04-httproute-parentref-roto

Validar el error:

<img width="518" height="56" alt="image" src="https://github.com/user-attachments/assets/94b15be3-2246-4169-b833-8006713dfd3d" />


Primero debo instalar la versión estándar v1.0.0 de los CRDs de Gateway API

<img width="412" height="102" alt="image" src="https://github.com/user-attachments/assets/92fe41ed-fcac-4f43-bf99-52ef4966fe18" />

Ahora si válido el error:

<img width="428" height="114" alt="image" src="https://github.com/user-attachments/assets/213bb346-6d21-452b-b11c-4769ab756e17" />

<img width="362" height="143" alt="image" src="https://github.com/user-attachments/assets/36add3c0-1c9f-479f-9062-2306bf0e44db" />

<img width="344" height="126" alt="image" src="https://github.com/user-attachments/assets/c45d3714-83ef-4dd5-9f5c-8170fe55be46" />

Se corrige el puerto y gateway:

<img width="328" height="122" alt="image" src="https://github.com/user-attachments/assets/3f1aed3c-f1e1-4ad6-8643-6fcb72841bc4" />

<img width="418" height="158" alt="image" src="https://github.com/user-attachments/assets/7d1bc7e1-f4bf-487d-af0a-6710b361a553" />


- **Causa raíz:** El recurso `HTTPRoute` apuntaba en `parentRefs` a un Gateway inexistente (`gateway-fantasma`) y en `backendRefs` al puerto `8080`, cuando `cocina-svc` responde en el puerto `80`. Además, la API extendida requería la instalación previa de los CRDs de Gateway API (`gateway.networking.k8s.io/v1`).
- **Solución:** Se instalaron los CRDs estándar de Gateway API, se reasignó `parentRefs.name` a `kubecafe-gateway`, se corrigió el puerto en `backendRefs.port` a `80` y se ajustó la sangría de YAML.
- **Aprendizaje:** La Gateway API desacopla las responsabilidades de infraestructura y aplicación: el objeto `Gateway` maneja los puntos de entrada, mientras que los `HTTPRoute` enlazan las rutas URL (`/api`) con los servicios correspondientes mediante `parentRefs` (entrada) y `backendRefs` (destino).
```

---

## 4️⃣ 🚀 Aplicación real y próximos pasos

Estos conceptos son clave para estructurar arquitecturas de microservicios resilientes y seguras en entornos de CI/CD sobre Kubernetes. Comprender el correcto mapeo entre port, targetPort y nodePort evita caídas en producción por Connection Refused, mientras que la Gateway API facilita la migración hacia estrategias de enrutamiento modernas (Canary Releases, Traffic Splitting y migración de Ingress tradicionales).

---

## 5️⃣ ❓ Dudas abiertas para revisar en clase

Me gustaría profundizar en clase sobre las mejores prácticas de seguridad para limitar los rangos de puertos  NodePort (30000-32767) cuando se trabaja en clústeres multitenant o en ambientes de nube híbrida.

---

<div align="center">
  <sub>🏔️☕ Bitácora registrada en <b><a href="https://github.com/edwinbermudez91/Fundamentos-Kubernetes">De Cero a Capitán en Kubernetes — Cloud Native Medellín (CNCF)</a></b></sub>
</div>
