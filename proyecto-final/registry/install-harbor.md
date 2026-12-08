# 🐳 Guía Paso a Paso: Registry Privado con Harbor vía Helm

En entornos multi-nodo o con máquina pivote (como `dev-machine` en **iximiuz Labs**), las imágenes construidas con `docker build` solo existen en la máquina pivote y **los nodos worker del clúster no pueden descargarlas**.

Para resolverlo de forma profesional, instalaremos **Harbor** (registro OCI/Docker empresarial) **dentro del clúster Kubernetes usando Helm** y publicaremos ahí nuestras 3 imágenes (`caja`, `barista`, `mostrador`). Así funcionará igual tanto en **Kind local** como en **iximiuz Labs**, tanto para **Helm (Misión 3)** como para **Argo CD (Misión 5)**.

---

## 1️⃣ Instalar Harbor en el Clúster mediante Helm

```bash
# 1. Agregar el repositorio oficial de Harbor y actualizar índices
helm repo add harbor https://helm.goharbor.io
helm repo update

# 2. Crear el namespace harbor
kubectl create namespace harbor --dry-run=client -o yaml | kubectl apply -f -

# 3. Obtener la IP interna de un nodo del clúster
export NODE_IP=$(kubectl get nodes -o jsonpath='{.items[0].status.addresses[?(@.type=="InternalIP")].address}')
echo "🐳 Harbor Node IP: $NODE_IP"

# 4. Instalar Harbor vía Helm (NodePort HTTP 30002, con persistencia y Trivy activos)
helm upgrade --install harbor harbor/harbor \
  --namespace harbor \
  --set expose.type=nodePort \
  --set expose.tls.enabled=false \
  --set externalURL="http://${NODE_IP}:30002" \
  --set harborAdminPassword="Harbor12345" \
  --set persistence.enabled=true \
  --set trivy.enabled=true

# 5. Esperar a que los componentes principales de Harbor estén listos (~2-3 min)
kubectl wait --for=condition=Available deployment/harbor-core -n harbor --timeout=5m
kubectl wait --for=condition=Available deployment/harbor-portal -n harbor --timeout=5m
kubectl wait --for=condition=Available deployment/harbor-registry -n harbor --timeout=5m
kubectl get pods,pvc -n harbor
```

> 💡 **Persistencia y Trivy activos:** Harbor creará `PVC`s para `registry`, `database`, `redis`, `jobservice` y `trivy` usando el `StorageClass` por defecto del clúster (configurado en Misión 0) y habilitará el escaneo automático de vulnerabilidades con **Trivy** desde la UI.

---

## 2️⃣ Configurar Docker y `containerd` para el Registry HTTP (`$NODE_IP:30002`)

Como Harbor en laboratorio corre por **HTTP** en `http://$NODE_IP:30002`, tanto **Docker** (en tu máquina local o pivote `dev-machine`) como **`containerd`** (en los nodos del clúster) deben permitir este registry sin TLS.

### A. Docker (en tu computador o `dev-machine`)

- **En Linux / `dev-machine` (iximiuz Labs):**
  ```bash
  export NODE_IP=$(kubectl get nodes -o jsonpath='{.items[0].status.addresses[?(@.type=="InternalIP")].address}')
  sudo python3 -c "
  import json, os
  path = '/etc/docker/daemon.json'
  data = json.load(open(path)) if os.path.exists(path) else {}
  regs = set(data.get('insecure-registries', []))
  regs.add('${NODE_IP}:30002')
  data['insecure-registries'] = sorted(regs)
  json.dump(data, open(path, 'w'), indent=2)
  "
  sudo systemctl restart docker
  ```
- **En macOS / Windows (Docker Desktop):** abre **Settings → Docker Engine**, agrega `"insecure-registries": ["<NODE_IP>:30002"]` y haz clic en **Apply & Restart**.

### B. `containerd` en los nodos del clúster

- **🅰️ Si usas Kind (Local):**
  ```bash
  export NODE_IP=$(kubectl get nodes -o jsonpath='{.items[0].status.addresses[?(@.type=="InternalIP")].address}')
  for node in $(kind get nodes --name "$(kind get clusters | head -n 1)"); do
    docker exec "$node" mkdir -p "/etc/containerd/certs.d/${NODE_IP}:30002"
    docker exec -i "$node" tee "/etc/containerd/certs.d/${NODE_IP}:30002/hosts.toml" >/dev/null <<EOF
  server = "http://${NODE_IP}:30002"
  [host."http://${NODE_IP}:30002"]
    capabilities = ["pull", "resolve"]
    skip_verify = true
  EOF
  done
  ```

- **🅱️ Si usas iximiuz Labs (`cplane-01`, `node-01`, `node-02`):**
  ```bash
  export NODE_IP=$(kubectl get nodes -o jsonpath='{.items[0].status.addresses[?(@.type=="InternalIP")].address}')
  for host in $(kubectl get nodes -o jsonpath='{.items[*].metadata.name}'); do
    ssh -o StrictHostKeyChecking=no "$host" "sudo mkdir -p /etc/containerd/certs.d/${NODE_IP}:30002 && sudo tee /etc/containerd/certs.d/${NODE_IP}:30002/hosts.toml >/dev/null <<EOF
  server = \"http://${NODE_IP}:30002\"
  [host.\"http://${NODE_IP}:30002\"]
    capabilities = [\"pull\", \"resolve\"]
    skip_verify = true
  EOF"
  done
  ```

---

## 3️⃣ Crear el Proyecto `kubecafe` en Harbor y Subir las 3 Imágenes

```bash
export NODE_IP=$(kubectl get nodes -o jsonpath='{.items[0].status.addresses[?(@.type=="InternalIP")].address}')

# 1. Crear el proyecto público 'kubecafe' en Harbor vía API (evita necesitar imagePullSecrets)
curl -s -u admin:Harbor12345 -X POST "http://${NODE_IP}:30002/api/v2.0/projects" \
  -H "Content-Type: application/json" \
  -d '{"project_name":"kubecafe","public":true}'

# 2. Iniciar sesión en Harbor desde Docker
docker login "${NODE_IP}:30002" -u admin -p Harbor12345

# 3. Etiquetar y subir las 3 imágenes construidas en Misión 2
docker tag kubecafe-caja:1.0.0 "${NODE_IP}:30002/kubecafe/kubecafe-caja:1.0.0"
docker tag kubecafe-barista:1.0.0 "${NODE_IP}:30002/kubecafe/kubecafe-barista:1.0.0"
docker tag kubecafe-mostrador:1.0.0 "${NODE_IP}:30002/kubecafe/kubecafe-mostrador:1.0.0"

docker push "${NODE_IP}:30002/kubecafe/kubecafe-caja:1.0.0"
docker push "${NODE_IP}:30002/kubecafe/kubecafe-barista:1.0.0"
docker push "${NODE_IP}:30002/kubecafe/kubecafe-mostrador:1.0.0"
```

> 🌐 **UI de Harbor:** puedes abrir `http://$NODE_IP:30002` (o exponer el puerto `30002` en **Expose HTTP(S) Ports** si estás en iximiuz Labs) e iniciar sesión con usuario **`admin`** y contraseña **`Harbor12345`** para ver tus 3 imágenes dentro del proyecto **`kubecafe`**.

---

## 4️⃣ Configurar tu `mi-sucursal.yaml` con las Imágenes de Harbor

Actualiza `aportes-comunidad/soluciones-retos/TU-USUARIO-GITHUB/proyecto-final/mi-sucursal.yaml` para que **Helm (Misión 3)** y **Argo CD (Misión 5)** descarguen siempre las imágenes desde Harbor *(recuerda que `barista:` ya existe con `replicaCount: 1`, agrega `image:` dentro de ese mismo bloque sin duplicar `barista:`)*:

```yaml
barista:
  replicaCount: 1
  image:
    repository: "<NODE_IP>:30002/kubecafe/kubecafe-barista"

# ... (networkPolicy y pdb existentes) ...

caja:
  image:
    repository: "<NODE_IP>:30002/kubecafe/kubecafe-caja"
mostrador:
  image:
    repository: "<NODE_IP>:30002/kubecafe/kubecafe-mostrador"
```

---

## ⬅️ Siguiente paso: Volver al Proyecto Final (Misión 3)

Una vez instaladas y subidas las 3 imágenes a Harbor, regresa a la guía principal para validar y desplegar tu Helm Chart:

- [**Volver a Misión 3 en `proyecto-final/README.md`**](../README.md#misión-3️⃣-registry-harbor-helm-y-despliegue-con-storageclass-dinámico-40-xp)
