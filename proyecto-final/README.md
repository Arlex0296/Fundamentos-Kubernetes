# 🎓 Proyecto Final: KubeCafé Express — *Abre tu Sucursal Cloud Native & Sello Capitán K8s* 🥇

<p align="center">
  <img src="../recursos/insignias/proyecto-final.svg" width="180" alt="Insignia Proyecto Final: KubeCafé Express — Arquitecto K8s" />
</p>

¡Felicidades por llegar al **Proyecto Final** del workshop **Fundamentos de Kubernetes (7 Semanas)**! 🚀  
Aquí integrarás **todo lo aprendido** en una arquitectura real de producción con **Docker**, **Kind + Cilium**, **PostgreSQL en `StatefulSet` con `StorageClass` dinámico**, **Zero Trust `NetworkPolicy`**, **Helm**, **Observabilidad (`/metrics`)** y **GitOps con Argo CD** apuntando a **tu propio Fork de GitHub**.

---

## 🗺️ Arquitectura Completa

```mermaid
flowchart LR
    DEV["👩‍💻 Tu Fork en GitHub<br/>(TU-USUARIO/Fundamentos-Kubernetes)<br/>Chart + mi-sucursal.yaml"] -->|"GitOps Sync<br/>(Multi-Source)"| ARGO["🐙 Argo CD<br/>(Auto-Sync + Self-Heal)"]

    ARGO -->|"Aprovisiona"| NS

    subgraph NS["☕ Namespace: kubecafe-express (Zero Trust)"]
        direction LR
        FE["🖥️ Mostrador (Nginx · 2 réplicas)<br/>Non-Root · RO RootFS · PDB<br/>Tablero Vivo + Sello Capitán"] -->|"TCP 8000<br/>✅ NetPol"| API["🧾 Caja (Python · 2 réplicas)<br/>initContainer wait-for-db<br/>/health · /ready · /metrics · PDB"]
        WORKER["👨‍🍳 Barista (Worker · 1 ➔ 3)<br/>Sin puertos · Escalable / HPA<br/>Procesa cola en paralelo"] -->|"TCP 8000 + X-API-Key<br/>✅ NetPol"| API
        API -->|"TCP 5432 (Único autorizado)<br/>✅ NetPol"| DB["🐘 Bodega DB (StatefulSet)<br/>PostgreSQL 16 Alpine · Headless Svc"]
        DB --> VCT[("💾 volumeClaimTemplates<br/>PVC ➔ StorageClass Dinámico ➔ PV")]
    end

    USER["👤 Navegador (:8080)"] --> FE
    INTRUSO["🚫 Pod Intruso"] -.->|"❌ Timeout (NetPol)"| DB

    style DEV fill:#1e293b,color:#fff
    style ARGO fill:#ea580c,color:#fff
    style NS fill:#f8fafc,stroke:#334155,color:#0f172a
    style FE fill:#0284c7,color:#fff
    style API fill:#7c3aed,color:#fff
    style WORKER fill:#d97706,color:#fff
    style DB fill:#0f766e,color:#fff
    style VCT fill:#16a34a,color:#fff
    style INTRUSO fill:#dc2626,color:#fff
```

---

## 🏆 Rúbrica de Evaluación (`+250 XP` ➔ ⚓ Capitán K8s 🥇)

Los puntos escalan según la **complejidad técnica** de cada misión:

| Misión | Dificultad | Entregable / Verificación | Puntos |
| :--- | :---: | :--- | :---: |
| **Misión 1 · Tu Marca Real** | ⭐ | Generar `mi-sucursal.yaml` y `argocd-application.yaml` con tu perfil de `asistentes.json` | **+10 XP** |
| **Misión 2 · Containerización** | ⭐⭐ | Construir las 3 imágenes (`UID 10001`, multi-stage) y probar con `docker compose up` | **+25 XP** |
| **Misión 3 · Kind + Helm + StatefulSet** | ⭐⭐⭐ | `kind load`, `helm lint`, despliegue con `StorageClass` dinámico y `helm test` en verde | **+40 XP** |
| **Misión 4 · Pruebas de Fuego (CKA/CKAD/CKS)** | ⭐⭐⭐⭐ | Escalar `barista` (`1 ➔ 3`), borrar `kubecafe-bodega-db-0` sin perder datos y validar bloqueo `5432` | **+55 XP** |
| **Misión 5 · GitOps con Argo CD** | ⭐⭐⭐⭐⭐ | Aprovisionar desde tu Fork y demostrar `Auto-Sync` + `Self-Heal` | **+60 XP** |
| **Misión 6 · Bitácora Paso a Paso y Comunidad** | ⭐⭐⭐⭐ | `bitacora.md` completa (**+50 XP**), `verificar-proyecto-final.sh` en verde, capturas y PR (**+10 XP**) | **+60 XP** |

### 🚀 Ruta Bonus a los `1,000 XP` (Rango Máximo: 🏆 Almirante K8s)
Con las 7 semanas (`400 XP`) + el Proyecto Final completo (`250 XP`) alcanzas **`650 XP`**. Para sumar los **`+350 XP` adicionales** y llegar a **`1,000 XP`**:

| Bonus | Qué entregar | Puntos |
| :--- | :--- | :---: |
| **Bonus Producción** | Activar `hpa.enabled: true`, `serviceMonitor.enabled: true` o `gateway.enabled: true` en `mi-sucursal.yaml` + captura en `evidencias/` | **+100 XP** |
| **Video Demo Completo** | Grabar un video mostrando todo tu proyecto KubeCafé Express funcionando (Kind + Helm + Argo CD) y poner la URL en `comunidad-bonus.json` (`video_demo_url`) | **+100 XP** |
| **Publicación en Redes** | Compartir tu logro en LinkedIn/X/Instagram con `#CloudNativeMedellin` y poner la URL en `comunidad-bonus.json` (`social_post_url`) | **+50 XP** |
| **Peer Review / Ayuda** | Revisar un PR o ayudar en un Issue del repo y registrar la URL en `comunidad-bonus.json` (`peer_review_url`) | **+50 XP** |
| **Contribución PR** | Abrir un PR de mejora al workshop (guía, fix, test o lab) y registrar la URL en `comunidad-bonus.json` (`contribucion_pr_url`) | **+50 XP** |

---

## 🧭 Las 6 Misiones Paso a Paso

### Misión 1️⃣ Pon tu Marca Real en el Proyecto

Desde la raíz de `Fundamentos-Kubernetes`, ejecuta el script generador con tu usuario de GitHub:

```bash
./proyecto-final/scripts/preparar-mi-sucursal.sh TU-USUARIO-GITHUB
```

Esto lee automáticamente tu perfil desde `asistentes.json` (nombre, rol, rango, XP y motivación original) y tus semanas completadas en `aportes-comunidad/`, creando tu carpeta en `aportes-comunidad/soluciones-retos/TU-USUARIO-GITHUB/proyecto-final/`.  
Edita `mi-sucursal.yaml` si quieres personalizar el nombre de tu cafetería, ciudad o bebida estrella (`signatureDrink`).

---

### Misión 2️⃣ Containeriza tu Cafetería (Semana 00)

```bash
cd proyecto-final

# 1. Construye las 3 imágenes endurecidas (todas corren como UID 10001 non-root)
docker build -t kubecafe-caja:1.0.0 ./app/caja
docker build -t kubecafe-barista:1.0.0 ./app/barista
docker build -t kubecafe-mostrador:1.0.0 ./app/mostrador
docker images | grep kubecafe

# (Opcional - Seguridad) Escanea vulnerabilidades con Trivy:
# trivy image --severity HIGH,CRITICAL kubecafe-caja:1.0.0

# 2. Prueba el stack completo localmente (PostgreSQL 16 + Caja + Barista + Mostrador)
docker compose up -d
curl -s http://localhost:8080/api/inspection | python3 -m json.tool
```

Abre `http://localhost:8080`, haz un pedido y apaga Compose antes de ir a Kubernetes:
```bash
docker compose down -v
```

---

### Misión 3️⃣ Carga en Kind y Despliega con Helm + `StorageClass` Dinámico

```bash
# 1. Carga las 3 imágenes en los nodos de tu clúster Kind
export KIND_CLUSTER=$(kind get clusters | head -n 1)
kind load docker-image kubecafe-caja:1.0.0 kubecafe-barista:1.0.0 kubecafe-mostrador:1.0.0 --name "$KIND_CLUSTER"

# 2. Valida el Chart con tu archivo personalizado
helm lint ./chart/kubecafe-express
helm template kubecafe ./chart/kubecafe-express \
  -f ../aportes-comunidad/soluciones-retos/TU-USUARIO-GITHUB/proyecto-final/mi-sucursal.yaml >/dev/null

# 3. Despliega tu sucursal
helm upgrade --install kubecafe ./chart/kubecafe-express \
  --namespace kubecafe-express \
  --create-namespace \
  -f ../aportes-comunidad/soluciones-retos/TU-USUARIO-GITHUB/proyecto-final/mi-sucursal.yaml

# 4. Verifica el StatefulSet y el aprovisionamiento dinámico (PVC -> StorageClass -> PV)
kubectl get sts,pods,pvc,pv,sc -n kubecafe-express

# 5. Ejecuta la prueba automatizada de Helm y obtén la URL NodePort del Mostrador
helm test kubecafe -n kubecafe-express
export NODE_IP=$(kubectl get nodes -o jsonpath='{.items[0].status.addresses[?(@.type=="InternalIP")].address}')
export MOSTRADOR_PORT=$(kubectl get svc kubecafe-mostrador -n kubecafe-express -o jsonpath='{.spec.ports[0].nodePort}')
echo "☕ Mostrador KubeCafé: http://$NODE_IP:$MOSTRADOR_PORT"
```

Abre **`http://$NODE_IP:$MOSTRADOR_PORT`** *(por defecto puerto `30080`)* y verifica que los 6 controles del **Sello de Inspección Capitán K8s** estén en verde (`✅`). *(También puedes inspeccionar las métricas en `http://$NODE_IP:$MOSTRADOR_PORT/api/metrics`)*.

---

### Misión 4️⃣ Pruebas de Fuego (CKA / CKAD / CKS)

1. **⚡ Hora Pico (Escalado en paralelo sin duplicar pedidos):**
   - En la web haz clic en **`⚡ Simular Hora Pico (5 pedidos)`**.
   - Escala los Baristas de 1 a 3 en caliente:
     ```bash
     kubectl scale deployment kubecafe-barista --replicas=3 -n kubecafe-express
     ```
   - Observa en el tablero cómo los 3 Pods (`kubecafe-barista-...`) toman pedidos en paralelo sin duplicarlos (`FOR UPDATE SKIP LOCKED` en PostgreSQL).

2. **🐘 Caos en la Bodega (Persistencia con `StatefulSet` + `PVC`):**
   - Elimina el Pod de PostgreSQL en pleno funcionamiento:
     ```bash
     kubectl delete pod kubecafe-bodega-db-0 -n kubecafe-express
     kubectl wait --for=condition=Ready pod/kubecafe-bodega-db-0 -n kubecafe-express --timeout=90s
     ```
   - Recarga `http://localhost:8080`: el `StatefulSet` lo recreó con el mismo nombre y **ningún pedido se perdió**.

3. **🧱 Zero Trust (`NetworkPolicy` bloqueando acceso a la BD `:5432`):**
   - Intenta conectarte a PostgreSQL directamente desde un Pod intruso (debe expirar por timeout):
     ```bash
     kubectl run intruso --rm -i --restart=Never --image=busybox:1.36 -n kubecafe-express -- \
       sh -c "nc -zv -w 3 kubecafe-bodega-db 5432 || echo '✅ Bloqueado por NetworkPolicy'"
     ```

---

### Misión 5️⃣ Aprovisionamiento GitOps con Argo CD desde tu Fork

Sigue la guía dedicada en [**`gitops/install-argocd.md`**](./gitops/install-argocd.md) para:
1. Instalar **Argo CD** en Kind y abrir su UI (`https://localhost:8443`).
2. Subir tu carpeta `aportes-comunidad/soluciones-retos/TU-USUARIO-GITHUB/proyecto-final/` a **tu propio Fork**.
3. Aplicar `gitops/argocd-project.yaml` y tu `argocd-application.yaml`.
4. Demostrar **Auto-Sync** (cambiando `barista.replicaCount: 3` vía `git push`) y **Self-Heal** (borrando un Deployment con `kubectl delete`).

---

### Misión 6️⃣ Certificado, Validador, PR y LinkedIn

1. En `http://$NODE_IP:$MOSTRADOR_PORT` (`NodePort` `30080`), haz clic en **`📸 Modo Certificado`** y guarda la captura en `evidencias/sello-capitan-k8s.png`.
2. Toma captura de Argo CD en verde (`Synced & Healthy`) y guárdala en `evidencias/argocd-synced.png`.
3. Completa las 4 respuestas técnicas en `aportes-comunidad/soluciones-retos/TU-USUARIO-GITHUB/proyecto-final/README.md` y registra tu avance paso a paso en `bitacora.md` (basado en [`proyecto-final/bitacora.md`](./bitacora.md)).
4. Ejecuta el validador automático antes de abrir tu PR:
   ```bash
   ./proyecto-final/scripts/verificar-proyecto-final.sh TU-USUARIO-GITHUB
   ```
5. Abre tu **Pull Request** hacia `main` en `Fundamentos-Kubernetes` y comparte tu logro en **LinkedIn**:

> ☕ **¡Abrí mi propia sucursal Cloud Native en Kubernetes!**  
> Completé el Proyecto Final **KubeCafé Express** del workshop **Fundamentos de Kubernetes (7 Semanas)** con **@Cloud Native Medellín**:  
> ✅ 3 microservicios containerizados (`non-root` `UID 10001`, multi-stage)  
> ✅ PostgreSQL en `StatefulSet` con `StorageClass` dinámico y `initContainer`  
> ✅ Zero Trust con `NetworkPolicy`, `readOnlyRootFilesystem`, `PDB` y `/metrics` Prometheus  
> ✅ Aprovisionado con **Helm** y **GitOps en Argo CD (`Auto-Sync` + `Self-Heal`)** desde mi Fork  
> 🔗 Mi Fork y bitácora: `https://github.com/TU-USUARIO-GITHUB/Fundamentos-Kubernetes`  
> #Kubernetes #DevOps #CloudNative #ArgoCD #Helm #Docker #SRE

---

## 🛟 Troubleshooting Rápido

| Síntoma | Causa más común | Solución rápida |
| :--- | :--- | :--- |
| `ImagePullBackOff` | No cargaste las imágenes locales en Kind | Ejecuta `kind load docker-image kubecafe-caja:1.0.0 kubecafe-barista:1.0.0 kubecafe-mostrador:1.0.0 --name "$KIND_CLUSTER"` |
| `kubecafe-bodega-db-0` en `Pending` | El clúster no tiene `StorageClass` por defecto | Revisa `kubectl get sc` y define `database.storageClassName` en `mi-sucursal.yaml` |
| `pod/kubecafe-caja` espera en `Init:0/1` | PostgreSQL aún está inicializando la BD | Espera ~20s o revisa `kubectl logs kubecafe-bodega-db-0 -n kubecafe-express` |
| Pod `intruso` sí conecta al puerto `5432` | Tu clúster Kind usa `kindnet` (no soporta `NetworkPolicy`) | Usa el clúster con **Cilium** de `semana-01-arquitectura/0.prepara-tu-laboratorio` |
| Argo CD muestra `ComparisonError` | No hiciste `git push` de `mi-sucursal.yaml` a tu Fork o la rama no es `main` | Verifica `repoURL` y `targetRevision` en `argocd-application.yaml` |
