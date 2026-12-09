# 🎓 Proyecto Final KubeCafé Express — @criguex

- **Participante:** Cristian Guerra (`@criguex`)
- **Sucursal:** `KubeCafé by criguex`
- **Rango previo:** ⚓ Capitán K8s (400 XP)
- **Semanas completadas:** `semana-00,semana-01,semana-02,semana-03,semana-04,semana-05,semana-06`

## 🧠 Bitácora Técnica (Respuestas de Arquitectura)

1. **¿Por qué usamos `StatefulSet` + `StorageClass` dinámico para PostgreSQL en lugar de un `Deployment` con `emptyDir`?**
   - *Tu respuesta:* Un `Deployment` no da identidad estable: si el Pod se recrea puede terminar en otro nodo, con otro nombre y sin ningún disco asociado, y `emptyDir` vive y muere con el Pod (al borrarlo se pierde todo). `StatefulSet` le da a `kubecafe-bodega-db-0` un nombre y un `Service` *headless* estables, y usa `volumeClaimTemplates` para que cada réplica tenga su propio `PVC` que el `StorageClass` dinámico (`standard` en Kind) vincula a un `PV` real. Cuando el Pod se recrea, Kubernetes reengancha el mismo `PVC`, así que los datos de PostgreSQL sobreviven al reinicio del Pod.

2. **¿Cómo protegiste la base de datos con `NetworkPolicy` (Zero Trust)?**
   - *Tu respuesta:* El namespace arranca con `kubecafe-default-deny-all`, que bloquea todo el tráfico de entrada y salida por defecto. Sobre esa base, `kubecafe-allow-caja-to-db-only` abre el puerto `5432` únicamente desde los Pods con `app=kubecafe-caja` hacia `kubecafe-bodega-db`; ningún otro Pod (ni `mostrador`, ni `barista`, ni un Pod intruso) puede alcanzar ese puerto. Lo verifiqué lanzando un Pod `busybox` dentro del mismo namespace: `nc -zv kubecafe-bodega-db 5432` expiró por timeout en vez de conectar, justo el comportamiento esperado de un `default-deny` con una sola excepción explícita.

3. **¿Qué ocurrió cuando borraste `pod/kubecafe-bodega-db-0` y por qué no se perdieron los pedidos?**
   - *Tu respuesta:* El controlador del `StatefulSet` detectó la réplica faltante y recreó `kubecafe-bodega-db-0` con la misma identidad (mismo nombre, mismo `Service` headless) y, lo más importante, volvió a montar el **mismo** `PersistentVolumeClaim` (`pgdata-kubecafe-bodega-db-0`), que sigue apuntando al mismo `PersistentVolume` en disco. El contenedor nuevo de PostgreSQL arrancó leyendo los archivos de datos que ya estaban en ese volumen, así que los 6 pedidos que tenía antes de borrar el Pod seguían ahí después: el PVC es lo que persiste, no el Pod.

4. **¿Qué demostraste con `Auto-Sync` y `Self-Heal` en Argo CD desde tu Fork?**
   - *Tu respuesta:* Con **Auto-Sync** demostré que mi Fork de GitHub es la única fuente de verdad: cambié `barista.replicaCount` de 1 a 3 en `mi-sucursal.yaml`, hice `git push`, y Argo CD aplicó el cambio en el clúster sin que yo ejecutara ni `kubectl` ni `helm` — el clúster convergió solo hacia lo que dice el repo. Con **Self-Heal** demostré lo contrario: borré manualmente `kubectl delete deployment kubecafe-mostrador` directo en el clúster (simulando un cambio accidental o no autorizado) y Argo CD lo detectó como una desviación (`OutOfSync`) y lo recreó solo en unos 11 segundos, sin que yo interviniera. Juntas, las dos pruebas muestran que el estado real del clúster no depende de lo que alguien ejecute a mano, sino de lo que está declarado en Git.

## 📸 Evidencias
- `evidencias/sello-capitan-k8s.png` *(Captura del Modo Certificado en KubeCafé Express)*
- `evidencias/argocd-synced.png` *(Captura de Argo CD en estado `Synced & Healthy`)*
