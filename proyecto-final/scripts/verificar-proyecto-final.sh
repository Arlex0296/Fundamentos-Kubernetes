#!/usr/bin/env bash
set -euo pipefail

REPO_ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)"
USER_GH="${1:-}"
TARGET_DIR="${2:-$REPO_ROOT/aportes-comunidad/soluciones-retos/$USER_GH/proyecto-final}"

if [[ -z "$USER_GH" ]]; then
  echo "Uso: $0 <TU-USUARIO-GITHUB> [directorio-a-validar-opcional]"
  exit 1
fi

echo "🔍 Validando Proyecto Final de @$USER_GH en: $TARGET_DIR"

for f in mi-sucursal.yaml argocd-application.yaml README.md; do
  if [[ ! -f "$TARGET_DIR/$f" ]]; then
    echo "❌ Falta el archivo obligatorio: $TARGET_DIR/$f"
    exit 1
  fi
  echo "✅ Encontrado: $f"
done

python3 - "$TARGET_DIR/mi-sucursal.yaml" "$TARGET_DIR/argocd-application.yaml" "$USER_GH" <<'PYEOF'
import sys, yaml

mi_sucursal, argo_app, user_gh = sys.argv[1], sys.argv[2], sys.argv[3]
with open(mi_sucursal, "r", encoding="utf-8") as f:
    s_data = yaml.safe_load(f)
assert s_data.get("participant", {}).get("ownerGithub"), "Falta participant.ownerGithub"

with open(argo_app, "r", encoding="utf-8") as f:
    a_data = yaml.safe_load(f)
sources = a_data.get("spec", {}).get("sources", [])
assert any(user_gh.lower() in str(src.get("repoURL", "")).lower() for src in sources), (
    f"argocd-application.yaml debe apuntar al Fork de {user_gh}"
)
print("✅ YAML válido y Argo CD apunta al Fork del participante")
PYEOF

helm lint "$REPO_ROOT/proyecto-final/chart/kubecafe-express"
helm template kubecafe "$REPO_ROOT/proyecto-final/chart/kubecafe-express" -f "$TARGET_DIR/mi-sucursal.yaml" >/dev/null
echo "✅ Helm Chart válido con mi-sucursal.yaml"

echo "🏆 ¡Validación completada! Listo para abrir tu PR en aportes-comunidad/."
