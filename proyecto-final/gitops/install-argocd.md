# 🐙 Guía Paso a Paso: Aprovisionamiento GitOps con Argo CD

En esta guía aprenderás a configurar **Argo CD** en tu clúster Kind para que **tu propio Fork de GitHub** sea la fuente única de verdad de tu sucursal **KubeCafé Express**.

---

## 1️⃣ Instalar Argo CD en el Clúster Kind

```bash
# 1. Crear el namespace e instalar los manifiestos oficiales estables de Argo CD
kubectl create namespace argocd --dry-run=client -o yaml | kubectl apply -f -
kubectl apply --server-side --force-conflicts -n argocd -f https://raw.githubusercontent.com/argoproj/argo-cd/stable/manifests/install.yaml

# 2. Esperar a que los componentes principales estén disponibles
kubectl wait --for=condition=Available deployment/argocd-server -n argocd --timeout=5m
kubectl wait --for=condition=Available deployment/argocd-repo-server -n argocd --timeout=3m
kubectl get pods -n argocd
```

## 2️⃣ Exponer Argo CD con `NodePort` y Obtener la Contraseña Inicial

```bash
# 1. Cambiar el Service argocd-server a NodePort
kubectl patch svc argocd-server -n argocd -p '{"spec": {"type": "NodePort"}}'

# 2. Obtener la IP del nodo y el puerto HTTPS asignado
export NODE_IP=$(kubectl get nodes -o jsonpath='{.items[0].status.addresses[?(@.type=="InternalIP")].address}')
export ARGO_PORT=$(kubectl get svc argocd-server -n argocd -o jsonpath='{.spec.ports[?(@.port==443)].nodePort}')
echo "🐙 Argo CD UI: https://$NODE_IP:$ARGO_PORT"

# 3. Obtener la contraseña inicial del usuario 'admin'
kubectl -n argocd get secret argocd-initial-admin-secret \
  -o jsonpath="{.data.password}" | base64 -d; echo
```
Abre **`https://$NODE_IP:$ARGO_PORT`** en tu navegador *(acepta el certificado autofirmado)* e inicia sesión con usuario **`admin`** y la contraseña obtenida.

> 💡 **¿Estás en iximiuz Labs?** Puedes abrir `https://$NODE_IP:$ARGO_PORT` desde el navegador Firefox del playground o exponer el puerto `ARGO_PORT` en **Expose HTTP(S) Ports**.

---

## 3️⃣ Conectar tu Fork con Argo CD (Multi-Source)

> ⚠️ **Importante:** Para que Argo CD lea tus archivos desde GitHub, primero debes hacer `git push` de tu carpeta `aportes-comunidad/soluciones-retos/<TU-USUARIO>/proyecto-final/` a **tu propio Fork**.

```bash
# 1. Aplicar el AppProject restrictivo de KubeCafé
kubectl apply -f proyecto-final/gitops/argocd-project.yaml

# 2. Aplicar tu Application personalizado (generado por preparar-mi-sucursal.sh)
kubectl apply -f aportes-comunidad/soluciones-retos/<TU-USUARIO>/proyecto-final/argocd-application.yaml

# 3. Ver el estado de sincronización (debe llegar a Synced / Healthy)
kubectl get applications -n argocd
```

> 💡 **¿Estás probando en local antes de hacer merge a `main`?**  
> Solo cambia `targetRevision: main` por el nombre de tu rama en `argocd-application.yaml` y vuelve a aplicar.

---

## 4️⃣ Las 2 Pruebas Mágicas de GitOps

### Prueba A: Auto-Sync (Cambio declarativo desde tu Fork)
1. Edita `aportes-comunidad/soluciones-retos/<TU-USUARIO>/proyecto-final/mi-sucursal.yaml` y cambia:
   ```yaml
   barista:
     replicaCount: 3
   ```
2. Haz `git add`, `git commit` y `git push` a **tu Fork**.
3. En la UI de Argo CD haz clic en **Refresh** (o espera el polling de ~3 min) ➔ verás cómo Argo CD escala automáticamente `kubecafe-barista` a **3 Pods** sin usar `kubectl` ni `helm`.

### Prueba B: Self-Heal (Protección contra cambios manuales)
1. Simula que alguien borra por error el Deployment del Mostrador directamente en el clúster:
   ```bash
   kubectl delete deployment kubecafe-mostrador -n kubecafe-express
   ```
2. Observa en la UI de Argo CD y con `kubectl get pods -n kubecafe-express -w`:  
   Gracias a **`selfHeal: true`**, Argo CD detecta el desvío (`OutOfSync`) y **recrea automáticamente** `kubecafe-mostrador` en segundos.

---

## ⬅️ Siguiente paso: Volver al Proyecto Final (Misión 6)

Una vez hayas validado **Auto-Sync** y **Self-Heal** en Argo CD (`Synced & Healthy`), vuelve a la guía principal para tomar tus capturas, completar tu bitácora y abrir tu Pull Request:

- 👉 [**Volver a Misión 6 en `proyecto-final/README.md`**](../README.md#misión-6️⃣-certificado-bitácora-validador-bonus-y-pr-60-xp)
