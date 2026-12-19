#!/usr/bin/env bash
# Pruebas destructivas solo en el clúster efímero de CI.
set -euo pipefail
cluster="${1:?Indica el nombre del clúster temporal kubecafe-ci-*}"
[[ "$cluster" == kubecafe-ci-* && "$(kubectl config current-context)" == "kind-$cluster" ]] || {
  echo "Se requiere un contexto Kind de CI aislado" >&2
  exit 1
}
kube() { kubectl --context "kind-$cluster" -n kubecafe-ci "$@"; }
kube delete pod cliente-ci aislado-ci --ignore-not-found --timeout=60s
helm test kubecafe --kube-context "kind-$cluster" -n kubecafe-ci --logs --timeout 3m

# El cliente autorizado alcanza el Mostrador y Caja.
kube run cliente-ci --image=busybox:1.36 --restart=Never \
  --labels=app=kubecafe-test,release=kubecafe --command -- sleep 600
kube wait --for=condition=Ready pod/cliente-ci --timeout=90s
cliente() { kube exec cliente-ci -- wget -T 5 -qO- "$@"; }
cliente http://kubecafe-caja:8000/ready
url=http://kubecafe-mostrador/api/orders
id=$(cliente --header='Content-Type: application/json' --post-data='{"customer":"CI","drink":"Tinto"}' "$url" | jq -er '.id')
pedido_listo() {
  cliente "$url" | jq -e --argjson id "$id" 'any(.orders[]; .id == $id and .status == "listo" and .customer == "CI")' >/dev/null
}
for intento in {1..30}; do
  if pedido_listo; then break; fi
  echo "Esperando al Barista ($intento/30)"
  sleep 2
done
pedido_listo
echo "Pedido $id listo"

kube rollout restart deployment/kubecafe-caja
kube rollout status deployment/kubecafe-caja --timeout=120s
pedido_listo
kube delete pod kubecafe-bodega-db-0 --timeout=60s
kube rollout status statefulset/kubecafe-bodega-db --timeout=120s
for intento in {1..15}; do
  if pedido_listo; then break; fi
  sleep 2
done
pedido_listo
echo "Persistencia del pedido verificada"

# El mismo destino responde al cliente autorizado. El segundo Pod solo tiene DNS.
kube run aislado-ci --image=busybox:1.36 --restart=Never --command -- sleep 120
kube wait --for=condition=Ready pod/aislado-ci --timeout=60s
cliente http://kubecafe-caja:8000/ready
kube exec aislado-ci -- nslookup -type=A kubecafe-caja.kubecafe-ci.svc.cluster.local.
kube exec aislado-ci -- sh -ec '
  if wget -T 4 -O- http://kubecafe-caja:8000/ready 2>/tmp/error; then
    echo "Conexión no autorizada a Caja" >&2
    exit 1
  fi
  cat /tmp/error
  grep -Ei "timed out|timeout" /tmp/error
'
echo "Aislamiento de red verificado"
