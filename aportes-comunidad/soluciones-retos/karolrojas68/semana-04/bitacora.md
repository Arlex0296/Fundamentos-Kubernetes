# 📔 Bitácora de Aprendizaje — 💾 Semana 04: Configuración y Datos Persistentes

> ⛵ **Tripulante:** [`@karolrojas68`](https://github.com/karolrojas68)  
> 🗓️ **Fecha de registro:** `2026-12-02`  
> 🎓 **Portafolio Principal:** [⬅️ Volver a mi Portafolio Profesional K8s](../README.md)

---

## 1️⃣ 💡 ¿Qué aprendí esta semana?

Aprendí a entender la configuración sensible de las aplicaciones mediante ConfigMaps y Secrets, además de comprender la persistencia de datos en Kubernetes diferenciando la provisión de volumen (PersistentVolume) y  (PersistentVolumeClaim).

---

## 2️⃣ 🧩 ¿Qué fue lo más retador y cómo lo resolví?

Lo más retador fue resolver el Reto 03 con un PVC atascado en estado `Pending`. Diagnostiqué que los PVCs son inmutables en su `spec` una vez desplegados en el API Server, entonces al ajustar el `storageClassName` y la capacidad requerida debia realizar la eliminación previa con `kubectl delete` para recrear los recursos y alcanzar el estado `Bound`.

---

## 3️⃣ 💻 Comandos y herramientas que practiqué

```bash
ROTO 01-configmap-clave-inexistente

diágnosticar Error:

<img width="520" height="115" alt="image" src="https://github.com/user-attachments/assets/e213822e-6167-4fd5-97d4-0c99aae76fc0" />

<img width="404" height="110" alt="image" src="https://github.com/user-attachments/assets/d3536414-ef88-4ace-be8e-309c1b361555" />

Corrección:

<img width="420" height="163" alt="image" src="https://github.com/user-attachments/assets/6119127f-fa55-489c-be52-408c8fa2d61e" />

<img width="437" height="65" alt="image" src="https://github.com/user-attachments/assets/7e1cde21-d1d2-4071-a24f-ebc745b39cbb" />


- **Causa raíz:** El Pod barista-reto-01 intentaba cargar la variable de entorno PRECIO_CAF` usando configMapKeyRef apuntando a la key: PRECIO_ESPRESSO`. Como el ConfigMap menu-precios-cfg solo contenía las claves PRECIO_TINTO y MONEDA, el motor Kubelet detuvo la creación del contenedor arrojando CreateContainerConfigError.
- **Solución:** Se actualizó configMapKeyRef.key a PRECIO_TINTO dentro del manifiesto del Pod.
- **Aprendizaje:** Las referencias a ConfigMaps en variables de entorno son estrictas y sincrónicas por defecto. Si una clave requerida no existe dentro del diccionario data, Kubernetes no iniciará el contenedor para evitar comportamientos impredecibles por variables nulas en tiempo de ejecución.
- 
ROTO 02-secret-base64-roto

Validación del error:

spec.containers{caja}: Error: secret "secreto-inexistente" not found

<img width="593" height="166" alt="image" src="https://github.com/user-attachments/assets/5bd0e652-3252-4a74-8fca-7bb4b3c65987" />

<img width="469" height="119" alt="image" src="https://github.com/user-attachments/assets/85cf12aa-d58b-41bf-808a-f19a76f575ca" />

Corrección:

<img width="335" height="239" alt="image" src="https://github.com/user-attachments/assets/266d3c9f-9e5b-45bf-9b22-fa23364f9390" />

<img width="428" height="80" alt="image" src="https://github.com/user-attachments/assets/9703b5e3-7ce6-4e08-8fe7-677997526024" />


- **Causa raíz:** El Pod caja-reto-02 fallaba al iniciar con CreateContainerConfigError porque secretKeyRef solicitaba un objeto inexistente (name: secreto-inexistente) y una clave no definida (key: TOKEN_SECRETO).
- **Solución:** Se actualizó secretKeyRef.name a credenciales-kubecafe y secretKeyRef.key a API_TOKEN para alinearlo con el objeto Secret declarado.
- **Aprendizaje:** Kubernetes no permite la instanciación de un contenedor si alguna de sus variables de entorno depende de un objeto Secret o clave inexistente, garantizando que la aplicación no arranque con credenciales nulas o no configuradas.


ROTO 3  03-pvc-pendiente-storageclass

Validar error:

<img width="554" height="109" alt="image" src="https://github.com/user-attachments/assets/2257bcef-6f38-49b0-b0d0-a5bc2c2188bb" />


  Warning  ProvisioningFailed  12s (x3 over 32s)  persistentvolume-controller  storageclass.storage.k8s.io "ssd-ultra-inexistente" not found
<img width="516" height="153" alt="image" src="https://github.com/user-attachments/assets/cca8bc84-74f5-4981-af11-5414054fb29a" />

<img width="430" height="247" alt="image" src="https://github.com/user-attachments/assets/94b7be3e-01f7-4e74-884e-cf3ee21766ac" />


Corrección:

<img width="392" height="265" alt="image" src="https://github.com/user-attachments/assets/3517c0b4-7a49-4424-82ff-9efd10bc1693" />

Se deben eliminar los recursos creados anteriormente para que tome los cambios del storageClassName 

<img width="425" height="134" alt="image" src="https://github.com/user-attachments/assets/9133cd7e-0e06-47b8-8bce-284b1de29ee9" />

<img width="553" height="73" alt="image" src="https://github.com/user-attachments/assets/70d6ea94-4fbf-4708-88b7-1aa273b7b080" />

Se válida corrección:

<img width="369" height="74" alt="image" src="https://github.com/user-attachments/assets/ec4f04dc-6407-4a22-ac92-02a95d2c799d" />

<img width="583" height="152" alt="image" src="https://github.com/user-attachments/assets/2ad29b48-da58-4f75-aff0-0feb9d4a9794" />

- **Causa raíz:** El PersistentVolumeClaim (PVC) quedaba en estado Pending debido a una discrepancia en storageClassName (ssd-ultra-inexistente vs manual) y capacidad solicitada (50Gi vs 1Gi). Además, al intentar aplicar la solución sobre el recurso ya desplegado, kubectl apply no actualizaba el campo por la inmutabilidad intrínseca del spec en los PVCs de Kubernetes.
- **Solución:** Se eliminaron los recursos previos con kubectl delete, se alineó storageClassName: manual y requests.storage: 1Gi en el manifiesto YAML y se re-aplicaron desde cero los objetos para obtener el estado Bound.
- **Aprendizaje:** El spec de un PersistentVolumeClaim es inmutable una vez creado. Cambiar propiedades como el storageClassName requiere recrear el objeto (delete + apply) para que el API Server evalúe de nuevo las reglas de *binding* con los PVs disponibles.

ROTO 04-volumen-mountpath-roto

Validar error:
The Pod "pod-volumen-reto-04" is invalid: 

spec.containers[0].volumeMounts[0].name: Not found: "datos-kubecafe"
<img width="448" height="64" alt="image" src="https://github.com/user-attachments/assets/d3d258fd-f41b-41e8-9054-fb9d85cfbb0e" />


<img width="413" height="158" alt="image" src="https://github.com/user-attachments/assets/ef8f90d8-aa59-4459-93f7-11c0ff643765" />


Corrección:

<img width="540" height="133" alt="image" src="https://github.com/user-attachments/assets/c52e594f-7df9-4636-ba77-7a63dc3b5f70" />

<img width="434" height="128" alt="image" src="https://github.com/user-attachments/assets/83f9035b-cad0-4b77-9daf-43622a4a395d" />


<img width="443" height="128" alt="image" src="https://github.com/user-attachments/assets/9a047a87-0fab-455c-9ea8-249366b91ba8" />

- **Causa raíz:** El Pod pod-volumen-reto-04 fue rechazado por el API Server debido a que no concordaba en el identificador de volumen: volumeMounts.name especificaba datos-kubecafe mientras que volumes.name declaraba volumen-bodega.
- **Solución:** Se igualó el atributo name en ambas secciones a volumen-bodega 
- **Aprendizaje:*. Si el identificador declarado en volumeMounts no existe en la lista volumes, la especificación del Pod es inválida y el API Server rechaza su creación.

ROTO 05-configmap-volumen-roto

Validar error:

MountVolume.SetUp failed for volume "html-vol" : configmap references non-existent config key: menu.html

<img width="586" height="135" alt="image" src="https://github.com/user-attachments/assets/ef12c9be-d4cf-4b58-9997-0eff3046c935" />


<img width="353" height="152" alt="image" src="https://github.com/user-attachments/assets/5372534f-89c7-4287-898a-895c9186906f" />

Corrección:

<img width="317" height="152" alt="image" src="https://github.com/user-attachments/assets/d17cfb5d-7338-4ace-a233-c2a944ff6dca" />


<img width="448" height="163" alt="image" src="https://github.com/user-attachments/assets/2162e426-e1b9-4e98-922f-6d002c5feb81" />




- **Causa raíz:** El Pod web-reto-05 quedaba bloqueado en ContainerCreating debido a que la proyección del volumen html-vol especificaba key: menu.html en volumes[0].configMap.items, mientras que el ConfigMap menu-html-reto-05 registraba el archivo bajo el identificador pagina.html.
- **Solución:** Se alineó el atributo key a pagina.html manteniendo path: index.html para que el archivo se exponga como el index de Nginx, y se corrigió la sangría YAML.
- **Aprendizaje:** Al proyectar selecciones específicas de un ConfigMap mediante items, Kubelet exige correspondencia exacta con las claves definidas en data. Mapear una clave inexistente interrumpe la fase de montaje del sistema de archivos previo a la inicialización del contenedor.
```

---

## 4️⃣ 🚀 Aplicación real y próximos pasos

Aplicaré esta gestión de configuración y volúmenes en pipelines de CI/CD para garantizar que los contenedores sean agnósticos al entorno, inyectando secretos dinámicamente y asegurando la persistencia adecuada de bases de datos y archivos mediante PersistentVolumeClaims en clústeres de producción.

---

## 5️⃣ ❓ Dudas abiertas para revisar en clase

Me gustaría profundizar en clase sobre el comportamiento y las mejores prácticas del ciclo de vida de los volúmenes cuando se utilizan políticas de recolección (reclaimPolicy: Retain vs Delete) al eliminar PersistentVolumeClaims.

---

<div align="center">
  <sub>🏔️☕ Bitácora registrada en <b><a href="https://github.com/edwinbermudez91/Fundamentos-Kubernetes">De Cero a Capitán en Kubernetes — Cloud Native Medellín (CNCF)</a></b></sub>
</div>
