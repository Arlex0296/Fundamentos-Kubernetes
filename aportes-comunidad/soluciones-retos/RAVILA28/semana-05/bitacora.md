# 📔 Bitácora de Aprendizaje — 🛡️ Semana 05: Salud, Límites y Seguridad (RBAC)

> ⛵ **Tripulante:** [`@RAVILA28`](https://github.com/RAVILA28)  
> 🗓️ **Fecha de registro:** `2026-12-07`  
> 🎓 **Portafolio Principal:** [⬅️ Volver a mi Portafolio Profesional K8s](../README.md)

---

## 1️⃣ 💡 ¿Qué aprendí esta semana?

Recordar temas de sonda y reques limits a nivel de deployment (entendiendo OOMKilled y CPU Throttling)


Resource quota, limits range  en namespace

- Namespace: kubecafe-sucursal: frontera lógica para aislar recursos por equipo o sucursal.
- ResourceQuota: cuota-sucursal: presupuesto máximo del Namespace (pods: &quot;4&quot;, requests.cpu: &quot;500m&quot;, requests.memory: &quot;256Mi&quot;, limits.cpu: &quot;1&quot;, limits.memory: &quot;512Mi&quot;).
- LimitRange: limites-defecto-sucursal: inyecta automáticamente defaultRequest (50m CPU / 64Mi RAM) y default (150m CPU / 128Mi RAM) en todo contenedor que no declare resources.

Seguridad (SecurityContext)

- runAsNonRoot: true + runAsUser: 10001 + runAsGroup: 10001: impide que el contenedor corra como root (UID 0).
- seccompProfile.type: RuntimeDefault: activa el filtro estándar de syscalls del runtime.
- allowPrivilegeEscalation: false: bloquea que un proceso escale privilegios (ej. binarios setuid).
- readOnlyRootFilesystem: true: monta /, /etc, /usr en solo lectura para impedir alteraciones en disco.
- capabilities.drop: [&quot;ALL&quot;]: elimina todas las Linux Capabilities extra del contenedor.
- volumeMounts: /tmp (emptyDir: {}): carpeta temporal escribible únicamente en /tmp.

RBAC

- ServiceAccount: barista-readonly: identidad dentro de default para autenticar Pods o procesos ante el API Server.
- Role: lector-pods-role: define permisos de solo lectura (verbs: [&quot;get&quot;, &quot;list&quot;, &quot;watch&quot;]) únicamente sobre resources: [&quot;pods&quot;] (apiGroups: [&quot;&quot;]).
- RoleBinding: asignar-lector-pods: conecta al sujeto (ServiceAccount: barista-readonly) con Role: lector-pods-role.


Network Policies


Lo interesantes es como  se complementa con metric server , prometheus y grafana

---

## 2️⃣ 🧩 ¿Qué fue lo más retador y cómo lo resolví?

- Diagnóstico y resolución de manifiestos en el laboratorio.

---

## 3️⃣ 💻 Comandos y herramientas que practiqué

# Paso 1: Instalar el manifiesto oficial de metrics-server
kubectl apply -f https://github.com/kubernetes-sigs/metrics-server/releases/latest/download/components.yaml

# Paso 1: Agregar repo Helm
helm repo add prometheus-community https://prometheus-community.github.io/helm-charts
helm repo update

# Paso 2: Instalar Prometheus + Grafana expuesto por NodePort 30300
helm upgrade --install kube-prometheus prometheus-community/kube-prometheus-stack \
  --namespace monitoring --create-namespace \
  --set grafana.adminPassword=prom-operator \
  --set grafana.service.type=NodePort \
  --set grafana.service.nodePort=30300 \
  --set alertmanager.enabled=false



# Paso 4: Valida permisos positivos y negativos con kubectl auth can-i
kubectl auth can-i get pods --as=system:serviceaccount:default:barista-readonly
kubectl auth can-i list pods --as=system:serviceaccount:default:barista-readonly
kubectl auth can-i delete pods --as=system:serviceaccount:default:barista-readonly
kubectl auth can-i get secrets --as=system:serviceaccount:default:barista-readonly
kubectl auth can-i get pods -n kube-system --as=system:serviceaccount:default:barista-readonly
kubectl auth can-i --list --as=system:serviceaccount:default:barista-readonly

---

## 4️⃣ 🚀 Aplicación real y próximos pasos

Seguir practicando en los laboratorios del workshop y aplicando buenas prácticas Cloud Native.

---

<div align="center">
  <sub>🏔️☕ Bitácora registrada en <b><a href="https://github.com/edwinbermudez91/Fundamentos-Kubernetes">De Cero a Capitán en Kubernetes — Cloud Native Medellín (CNCF)</a></b></sub>
</div>
