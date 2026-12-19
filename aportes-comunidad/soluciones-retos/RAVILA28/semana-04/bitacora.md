# 📔 Bitácora de Aprendizaje — 💾 Semana 04: Configuración y Datos Persistentes

> ⛵ **Tripulante:** [`@RAVILA28`](https://github.com/RAVILA28)  
> 🗓️ **Fecha de registro:** `2026-12-07`  
> 🎓 **Portafolio Principal:** [⬅️ Volver a mi Portafolio Profesional K8s](../README.md)

---

## 1️⃣ 💡 ¿Qué aprendí esta semana?

- Ver posible errores en PVC, configmap o secrect mal referenciados

---

## 2️⃣ 🧩 ¿Qué fue lo más retador y cómo lo resolví?

- Diagnóstico y resolución de manifiestos en el laboratorio.

---

## 3️⃣ 💻 Comandos y herramientas que practiqué

# Listar y acceder al contenido del ConfigMap (forma corta: cm)
kubectl get cm
kubectl describe configmap kubecafe-config
kubectl get configmap kubecafe-config -o yaml

# Listar Secrets y ver sus claves (sin exponer los valores)
kubectl get secrets
kubectl describe secret kubecafe-receta-secreta
kubectl get secret kubecafe-receta-secreta -o yaml
kubectl get secret kubecafe-receta-secreta -o jsonpath=&#39;{.data.DB_PASS}&#39; | base64 -d &amp;&amp; echo

kubectl get pv recetario-pv
kubectl get pvc recetario-pvc
kubectl describe pv recetario-pv
kubectl describe pvc recetario-pvc

#uso de Rancher 

# 1. Ver si existe un StorageClass por defecto:
kubectl get storageclass

# Si no aparece ninguno (&quot;No resources found&quot;), instala local-path y márcalo como default:
kubectl apply -f https://raw.githubusercontent.com/rancher/local-path-provisioner/v0.0.37/deploy/local-path-storage.yaml
kubectl patch storageclass local-path -p &#39;{&quot;metadata&quot;: {&quot;annotations&quot;:{&quot;storageclass.kubernetes.io/is-default-class&quot;:&quot;true&quot;}}}&#39;
kubectl get storageclass

# 2. Aplicar el PVC dinámico y el Deployment:
kubectl apply -f semana-04-configuracion-almacenamiento/1.ejemplos/07-storageclass-dinamico-stateful.yaml
kubectl wait --for=condition=available deployment/caja-persistente --timeout=90s
kubectl get pvc,pv
kubectl describe pod -l app=caja-persistente


kubectl get statefulset,pods,svc,pvc

---

## 4️⃣ 🚀 Aplicación real y próximos pasos

Seguir practicando en los laboratorios del workshop y aplicando buenas prácticas Cloud Native.

---

<div align="center">
  <sub>🏔️☕ Bitácora registrada en <b><a href="https://github.com/edwinbermudez91/Fundamentos-Kubernetes">De Cero a Capitán en Kubernetes — Cloud Native Medellín (CNCF)</a></b></sub>
</div>
