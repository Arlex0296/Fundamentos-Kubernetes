# 📔 Bitácora de Aprendizaje — ⚓ Semana 06: Empaquetado y Despliegues con Helm

> ⛵ **Tripulante:** [`@eandreaja`](https://github.com/eandreaja)  
> 🗓️ **Fecha de registro:** `2026-12-05`  
> 🎓 **Portafolio Principal:** [⬅️ Volver a mi Portafolio Profesional K8s](../README.md)

---

## 1️⃣ 💡 ¿Qué aprendí esta semana?

Aprendí que un chart de Helm tiene una ficha (&#96;Chart.yaml&#96;), valores configurables (&#96;values.yaml&#96;) y plantillas con huecos que Helm rellena. &#96;helm lint&#96; revisa el chart, &#96;helm template&#96; muestra el YAML final sin instalarlo, &#96;helm test&#96; corre las pruebas del chart, y cada &#96;install&#96;, &#96;upgrade&#96; y &#96;rollback&#96; suma una revisión que se ve en &#96;helm history&#96;. Esta semana hice los 6 retos rotos; los laboratorios de la semana 06 los dejo para otro momento.

---

## 2️⃣ 🧩 ¿Qué fue lo más retador y cómo lo resolví?

El reto 03: &#96;helm lint&#96; decía que el chart estaba bien, pero la instalación fallaba con &#96;apiVersion not set&#96;. Con &#96;helm template&#96; vi que faltaba &#96;nindent 12&#96; y, además, que Helm ejecuta las llaves dobles aunque estén dentro de un comentario: la pista del archivo original metía el bloque de recursos en la línea 2 y rompía el YAML. En el reto 04 elegí un puerto con nombre (&#96;targetPort: http&#96;) para que el Service siga al contenedor aunque cambie el número. En el reto 06 vi que Helm marca un upgrade como &#96;deployed&#96; aunque el Pod nuevo quede en &#96;ImagePullBackOff&#96;, y que el rollback crea una revisión nueva en vez de borrar la mala.

---

## 3️⃣ 💻 Comandos y herramientas que practiqué

```bash
helm lint ./01-chart-metadata-roto
helm template prueba ./03-template-indentacion-nindent
helm install reto01 ./01-chart-metadata-roto
helm upgrade reto04 ./04-service-port-mismatch
helm test r5 --logs
helm history r6
helm rollback r6 1
helm upgrade r6 ./06-helm-cli-upgrade-rollback -f ./06-helm-cli-upgrade-rollback/values-prod.yaml --wait
helm uninstall r6
./scripts/verificar-reto.sh eandreaja semana-06
```

---

## 4️⃣ 🚀 Aplicación real y próximos pasos

Quiero empaquetar mi proyecto de Python como un chart: la imagen, las réplicas y los puertos en &#96;values.yaml&#96;, una prueba con &#96;helm test&#96;, y &#96;--wait&#96; en cada upgrade para que Helm solo dé por bueno un despliegue cuando los Pods estén sanos.

---

## 5️⃣ ❓ Dudas abiertas para revisar en clase

El Pod de &#96;helm test&#96; quedó en el clúster después de &#96;helm uninstall&#96;. ¿Conviene ponerle siempre &#96;helm.sh/hook-delete-policy&#96; a las pruebas de un chart?

---

<div align="center">
  <sub>🏔️☕ Bitácora registrada en <b><a href="https://github.com/edwinbermudez91/Fundamentos-Kubernetes">De Cero a Capitán en Kubernetes — Cloud Native Medellín (CNCF)</a></b></sub>
</div>
