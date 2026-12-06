#!/usr/bin/env bash
set -euo pipefail

REPO_ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)"
USER_GH="${1:-}"
TARGET_DIR="${2:-$REPO_ROOT/aportes-comunidad/soluciones-retos/$USER_GH/proyecto-final}"

if [[ -z "$USER_GH" ]]; then
  echo "Uso: $0 <TU-USUARIO-GITHUB> [directorio-a-validar-opcional]"
  exit 1
fi

if [[ ! "$USER_GH" =~ ^[A-Za-z0-9]([A-Za-z0-9-]{0,37}[A-Za-z0-9])?$ ]]; then
  echo "❌ Usuario de GitHub inválido: '$USER_GH' (solo letras, números y guiones)."
  exit 1
fi

echo "🔍 Validando Proyecto Final de @$USER_GH en: $TARGET_DIR"

for f in mi-sucursal.yaml argocd-application.yaml README.md bitacora.md; do
  if [[ ! -f "$TARGET_DIR/$f" ]]; then
    echo "❌ Falta el archivo obligatorio: $TARGET_DIR/$f"
    exit 1
  fi
  echo "✅ Encontrado: $f"
done

python3 - "$TARGET_DIR" "$USER_GH" <<'PYEOF'
import json, pathlib, sys

try:
    import yaml
except ImportError:
    print("❌ Falta PyYAML (instala con: pip3 install pyyaml)")
    sys.exit(1)

target_dir = pathlib.Path(sys.argv[1])
user_gh = sys.argv[2]

with open(target_dir / "mi-sucursal.yaml", "r", encoding="utf-8") as f:
    s_data = yaml.safe_load(f)
assert s_data.get("participant", {}).get("ownerGithub"), "Falta participant.ownerGithub"

with open(target_dir / "argocd-application.yaml", "r", encoding="utf-8") as f:
    a_data = yaml.safe_load(f)
sources = a_data.get("spec", {}).get("sources", [])
assert any(user_gh.lower() in str(src.get("repoURL", "")).lower() for src in sources), (
    f"argocd-application.yaml debe apuntar al Fork de {user_gh}"
)
print("✅ YAML válido y Argo CD apunta al Fork del participante")

bonus_path = target_dir / "comunidad-bonus.json"
if bonus_path.exists():
    with open(bonus_path, "r", encoding="utf-8") as f:
        bonus = json.load(f)
    assert isinstance(bonus, dict), "comunidad-bonus.json debe ser un objeto JSON"
    print("✅ comunidad-bonus.json válido")

readme_txt = (target_dir / "README.md").read_text(encoding="utf-8")
if "*Tu respuesta:* ..." in readme_txt:
    print("⚠️  Aviso: aún quedan respuestas sin completar ('...') en README.md")

evidencias_dir = target_dir / "evidencias"
imgs = [p for p in evidencias_dir.glob("*") if p.suffix.lower() in {".png", ".jpg", ".jpeg", ".webp"}] if evidencias_dir.exists() else []
if imgs:
    print(f"✅ Evidencias encontradas ({len(imgs)}): {', '.join(p.name for p in imgs)}")
else:
    print("⚠️  Aviso: aún no hay capturas (.png/.jpg) en evidencias/")
PYEOF

helm lint "$REPO_ROOT/proyecto-final/chart/kubecafe-express"
helm template kubecafe "$REPO_ROOT/proyecto-final/chart/kubecafe-express" -f "$TARGET_DIR/mi-sucursal.yaml" >/dev/null
echo "✅ Helm Chart válido con mi-sucursal.yaml"

echo "🏆 ¡Validación completada! Listo para abrir tu PR en aportes-comunidad/."
