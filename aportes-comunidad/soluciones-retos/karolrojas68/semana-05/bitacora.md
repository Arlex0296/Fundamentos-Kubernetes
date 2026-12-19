# 📔 Bitácora de Aprendizaje — 🛡️ Semana 05: Salud, Límites y Seguridad (RBAC)

> ⛵ **Tripulante:** [`@karolrojas68`](https://github.com/karolrojas68)  
> 🗓️ **Fecha de registro:** `2026-12-11`  
> 🎓 **Portafolio Principal:** [⬅️ Volver a mi Portafolio Profesional K8s](../README.md)

---

## 1️⃣ 💡 ¿Qué aprendí esta semana?

Aprendí a garantizar la resiliencia y el control de recursos de las aplicaciones mediante sondas de salud (livenessProbe) y cuotas de memoria (requests/limits), así como brindarle  seguridad al clúster aplicando contextos sin privilegios (runAsNonRoot) y el principio de mínimo privilegio con RBAC (Role y RoleBinding).

---

## 2️⃣ 🧩 ¿Qué fue lo más retador y cómo lo resolví?

Diagnosticar y resolver bloqueos en tiempo de ejecución como OOMKilled (Exit Code 137) por límites insuficientes de RAM y CreateContainerConfigError al imponer runAsNonRoot: true sobre una imagen oficial de Nginx que arrancaba como root en el puerto privilegiado 80, solucionándolo al migrar a nginxinc/nginx-unprivileged:alpine en el puerto 8080.

---

## 3️⃣ 💻 Comandos y herramientas que practiqué

ROTO 01-liveness-probe-ruta-rota

Validación del error:

![captura](./assets/9c0189ae-1a56-4b2d-b332-8015e0c6e1a8.png)

![captura](./assets/508ef0d8-609d-4587-a489-efb95b7ffe99.png)

Unhealthy: Liveness probe failed: HTTP probe failed with statuscode: 404: Significa que el agente del nodo (kubelet) hizo una petición HTTP GET al servidor web (Nginx) dentro de tu contenedor usando la ruta configurada (/ruta-inexistente-999), y Nginx le respondió con un código de error 404 (No encontrado). Para Kubernetes, cualquier código HTTP distinto de 200 a 399 significa que la aplicación está  Unhealthy


Killing: Container web failed liveness probe, will be restarted: Como el manifiesto tiene configurado failureThreshold: 2, después de fallar 2 veces seguidas, kubelet asume que la aplicación se quedó colgada o rota y destruye el contenedor (Killing) para volver a crearlo desde cero (will be restarted) intentando recuperarlo.


Solución:

Se debe de volver a crear ya que el livenessProbe no es editable dinámicamente sobre un Pod en ejecución

![captura](./assets/4b2801c9-7014-4dec-982f-c5b6445f1e5b.png)


![captura](./assets/ca04b288-3578-491a-8a97-2ad2e5a14841.png)

![captura](./assets/040e5bb0-2671-44a8-8190-9abf4cb6b0a2.png)



- **Causa raíz:** La sonda livenessProbe consultaba /ruta-inexistente-999, provocando respuestas HTTP 404 en Nginx y haciendo que Kubelet reiniciara el contenedor tras superar failureThreshold: 2.
- **Solución:** Se corrigió livenessProbe.httpGet.path a &quot;/&quot; (donde Nginx responde HTTP 200) y se ajustó la indentación YAML.
- **Aprendizaje:** Un endpoint de livenessProbe mal configurado genera reinicios innecesarios en aplicaciones sanas; siempre debe apuntar a una ruta válida que devuelva códigos 200-399.


ROTO 02-pod-oomkilled-limite-bajo

Diágnostico:

![captura](./assets/3d9cbcf1-b713-4e35-a31a-d93134128c2e.png)

![captura](./assets/99e93cdc-941a-4bbf-91b4-ecc0404d0542.png)

![captura](./assets/77c0a63c-29e8-48ba-9c2e-1dd69cd6bb1a.png)

El script de Python reserva una cadena en memoria de 24 MiB (24 * 1024 * 1024 bytes), sumado al consumo base del intérprete de Python (~10–15 MiB), lo que eleva el consumo real a ~35–40 MiB.
El manifiesto establece limits.memory: &quot;8Mi&quot; y requests.memory: &quot;8Mi&quot;, causando que el contenedor muera al instante y entre en CrashLoopBackOff.

Conclusión: Esta consumiendo más meoria RAM de la que tiene definida.


Solución

![captura](./assets/e9139286-7e48-466e-b2e5-9798659f39b6.png)


![captura](./assets/4cde483d-c0de-4908-97ed-5e47636078fe.png)

![captura](./assets/eaeeb361-2f6f-4ffc-b945-7752b7bc7d51.png)



- **Causa raíz:** El proceso de Python requería ~38 MiB de RAM en total (24 MiB del arreglo más el runtime), superando limits.memory: &quot;8Mi&quot; y provocando que el kernel lo terminara con OOMKilled (Exit Code 137).
- **Solución:** Se incrementaron requests.memory y limits.memory a &quot;64Mi&quot; y se corrigió la indentación YAML.
- **Aprendizaje:** A diferencia de la CPU (que solo sufre *throttling* al llegar al límite), superar limits.memory provoca la terminación del contenedor por el OOM Killer.


Roto  03-security-context-root-bloqueado

Diágnostico

![captura](./assets/979139ac-15d1-4807-8db7-d86273996791.png)

Error: container has runAsNonRoot and image will run as root

runAsNonRoot: true: Es una política de seguridad en securityContext que instruye a Kubelet a validar el usuario definido en los metadatos de la imagen (o en runAsUser) antes de arrancar el contenedor. Si el contenedor intenta ejecutarse con UID 0 (root), Kubelet bloquea su ejecución con el estado CreateContainerConfigError (&quot;container has runAsNonRoot and image will run as root&quot;).

La imagen oficial nginx:alpine está configurada por defecto para iniciar su proceso maestro como root (UID 0) y escuchar en el puerto privilegiado 80 (los puertos menores a 1024 requieren privilegios de superusuario en Linux).

Solución

![captura](./assets/42257adb-83df-4d80-aac2-0a129de02c93.png)

![captura](./assets/c3ed46df-eeb9-459b-8340-6140e123afc4.png)

- **Causa raíz:** La política securityContext.runAsNonRoot: true impide ejecutar contenedores con UID 0, bloqueando la imagen nginx:alpine en estado CreateContainerConfigError.
- **Solución:** Se reemplazó la imagen por nginxinc/nginx-unprivileged:alpine, se ajustó containerPort a 8080 y se corrigió la indentación YAML.
- **Aprendizaje:** Los contenedores sin privilegios `non-root) no pueden enlazar puertos menores a 1024 ni iniciar como UID 0, por lo que requieren imágenes preparadas para usuarios sin privilegios y puertos altos como 8080.

ROTO 04-rbac-permisos-insuficientes


Diagnóstico


El recurso auditor-pods-role otorga permiso únicamente sobre resources: [&quot;configmaps&quot;] con el verbo verbs: [&quot;create&quot;], dejando bloqueadas las operaciones get y list sobre pods para el ServiceAccount auditor-reto-04

El error dice q no puede listar ni obtener pods, no tengo permisos

![captura](./assets/937462b8-6562-498a-869f-b060b3f43bf2.png) 


Solución



Ya me sale que si tengo permisos para listar y obtener pods 



- **Causa raíz:** El Role auditor-pods-role otorgaba el verbo create sobre configmap`, denegando la lectura (get, list) de pods al ServiceAccount auditor-reto-04.
- **Solución:** Se actualizaron las reglas del Role a resources: [&quot;pods&quot;] y verbs: [&quot;get&quot;, &quot;list&quot;], corrigiendo además la sangría YAML en rules y subjects.
- **Aprendizaje:** El control de acceso basado en roles (RBAC) en Kubernetes opera por denegación explícita por defecto y se audita de forma preventiva mediante kubectl auth can-i --as=....

---

## 4️⃣ 🚀 Aplicación real y próximos pasos

Aplicaré estas prácticas como estándar en despliegues productivos y pipelines de CI/CD para evitar que contenedores con fugas de memoria afecten la estabilidad de los nodos, asegurar que ningún servicio se ejecute con privilegios de superusuario (UID 0) y auditar los permisos de las cuentas de servicio bajo el principio de least priviledge

---

## 5️⃣ ❓ Dudas abiertas para revisar en clase

No, todo muy claro

---

<div align="center">
  <sub>🏔️☕ Bitácora registrada en <b><a href="https://github.com/edwinbermudez91/Fundamentos-Kubernetes">De Cero a Capitán en Kubernetes — Cloud Native Medellín (CNCF)</a></b></sub>
</div>
