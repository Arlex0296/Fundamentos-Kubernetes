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

class UniqueKeyLoader(yaml.SafeLoader):
    def construct_mapping(self, node, deep=False):
        mapping = set()
        for key_node, _ in node.value:
            key = self.construct_object(key_node, deep=deep)
            if key in mapping:
                raise ValueError(
                    f"Clave YAML duplicada '{key}' en línea {key_node.start_mark.line + 1} "
                    f"(revisa no haber repetido '{key}:' dos veces)"
                )
            mapping.add(key)
        return super().construct_mapping(node, deep)

def load_strict_yaml(path: pathlib.Path):
    with open(path, "r", encoding="utf-8") as f:
        return yaml.load(f, Loader=UniqueKeyLoader)

s_data = load_strict_yaml(target_dir / "mi-sucursal.yaml")
assert isinstance(s_data, dict) and s_data.get("participant", {}).get("ownerGithub"), "Falta participant.ownerGithub"

a_data = load_strict_yaml(target_dir / "argocd-application.yaml")
sources = a_data.get("spec", {}).get("sources", [])
assert any(user_gh.lower() in str(src.get("repoURL", "")).lower() for src in sources), (
    f"argocd-application.yaml debe apuntar al Fork de {user_gh}"
)
print("✅ YAML válido (sin claves duplicadas) y Argo CD apunta al Fork del participante")

# Detectar Bonus Producción activo
bonus_features = []
if s_data.get("hpa", {}).get("enabled") is True:
    bonus_features.append("HPA")
if (
    s_data.get("monitoring", {}).get("serviceMonitor", {}).get("enabled") is True
    or s_data.get("serviceMonitor", {}).get("enabled") is True
):
    bonus_features.append("Observabilidad (ServiceMonitor)")
if s_data.get("gateway", {}).get("enabled") is True:
    bonus_features.append("Gateway API")
if bonus_features:
    print(f"🚀 Bonus Producción detectado (+100 XP): {', '.join(bonus_features)}")

bonus_path = target_dir / "comunidad-bonus.json"
if bonus_path.exists():
    with open(bonus_path, "r", encoding="utf-8") as f:
        bonus = json.load(f)
    assert isinstance(bonus, dict), "comunidad-bonus.json debe ser un objeto JSON"
    print("✅ comunidad-bonus.json válido")

readme_txt = (target_dir / "README.md").read_text(encoding="utf-8")
if "*Tu respuesta:* ..." in readme_txt:
    print("⚠️  Aviso: aún quedan respuestas sin completar ('...') en README.md")

bitacora_txt = (target_dir / "bitacora.md").read_text(encoding="utf-8")
if "`...`" in bitacora_txt:
    print("⚠️  Aviso: aún quedan campos sin completar ('`...`') en bitacora.md")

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
