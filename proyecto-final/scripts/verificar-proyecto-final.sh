#!/usr/bin/env bash
set -euo pipefail

REPO_ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)"
MODO="entrega"
ARGS=()
for a in "$@"; do
  if [[ "$a" == "--borrador" ]]; then MODO="borrador"; else ARGS+=("$a"); fi
done
USER_GH="${ARGS[0]:-}"
TARGET_DIR="${ARGS[1]:-$REPO_ROOT/aportes-comunidad/soluciones-retos/$USER_GH/proyecto-final}"

if [[ -z "$USER_GH" ]]; then
  echo "Uso: $0 [--borrador] <TU-USUARIO-GITHUB> [directorio-a-validar-opcional]"
  echo "  --borrador  mientras trabajas: lo pendiente se muestra como aviso y no falla (sin la bandera, modo entrega: lo pendiente es error)"
  exit 1
fi

if [[ ! "$USER_GH" =~ ^[A-Za-z0-9]([A-Za-z0-9-]{0,37}[A-Za-z0-9])?$ ]]; then
  echo "❌ Usuario de GitHub inválido: '$USER_GH' (solo letras, números y guiones)."
  exit 1
fi

echo "🔍 Validando Proyecto Final de @$USER_GH en: $TARGET_DIR (modo $MODO)"

for f in mi-sucursal.yaml argocd-application.yaml README.md bitacora.md; do
  if [[ ! -f "$TARGET_DIR/$f" ]]; then
    echo "❌ Falta el archivo obligatorio: $TARGET_DIR/$f"
    exit 1
  fi
  echo "✅ Encontrado: $f"
done

PYTHON_BIN=""
for py in python3 python; do
  if command -v "$py" >/dev/null 2>&1 && "$py" -c "import yaml" >/dev/null 2>&1; then
    PYTHON_BIN="$py"
    break
  fi
done
if [[ -z "$PYTHON_BIN" ]]; then
  for py in python3 python; do
    if command -v "$py" >/dev/null 2>&1 && "$py" -c "import sys" >/dev/null 2>&1; then
      PYTHON_BIN="$py"
      break
    fi
  done
fi
if [[ -z "$PYTHON_BIN" ]]; then
  echo "❌ Se requiere Python 3 (python3 o python) para ejecutar la validación."
  exit 1
fi

"$PYTHON_BIN" - "$TARGET_DIR" "$USER_GH" "$MODO" <<'PYEOF'
import json, pathlib, re, shutil, subprocess, sys

try:
    import yaml
    HAS_PYYAML = True
except ImportError:
    HAS_PYYAML = False

target_dir = pathlib.Path(sys.argv[1])
user_gh = sys.argv[2]
modo = sys.argv[3]

if HAS_PYYAML:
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
    if HAS_PYYAML:
        with open(path, "r", encoding="utf-8") as f:
            return yaml.load(f, Loader=UniqueKeyLoader)
    ruby_bin = shutil.which("ruby")
    if ruby_bin:
        ruby_script = (
            'require "yaml"; require "json"; '
            't = File.read(ARGV[0], encoding: "UTF-8"); '
            'check = lambda { |n| '
            '  if n.is_a?(Psych::Nodes::Mapping); '
            '    seen = {}; '
            '    n.children.each_slice(2) { |k, v| '
            '      if k.is_a?(Psych::Nodes::Scalar); '
            '        abort("Clave YAML duplicada \x27#{k.value}\x27 en línea #{k.start_line + 1} (revisa no haber repetido \x27#{k.value}:\x27 dos veces)") if seen[k.value]; '
            '        seen[k.value] = true; '
            '      end; '
            '      check.call(v); '
            '    }; '
            '  elsif n.respond_to?(:children) && n.children; '
            '    n.children.each { |c| check.call(c) }; '
            '  end '
            '}; '
            'check.call(Psych.parse_stream(t)); '
            'begin; d = YAML.safe_load(t, aliases: true); rescue ArgumentError; d = YAML.safe_load(t); end; '
            'puts JSON.dump(d)'
        )
        res = subprocess.run(
            [ruby_bin, "-e", ruby_script, str(path)],
            capture_output=True,
            text=True,
            encoding="utf-8",
        )
        if res.returncode != 0:
            raise ValueError(f"Error de sintaxis YAML en {path.name}: {res.stderr.strip()}")
        return json.loads(res.stdout)
    print("❌ Falta PyYAML (instala con: pip3 install pyyaml) o Ruby para validar YAML localmente.")
    sys.exit(1)

s_data = load_strict_yaml(target_dir / "mi-sucursal.yaml")
assert isinstance(s_data, dict) and s_data.get("participant", {}).get("ownerGithub"), "Falta participant.ownerGithub"

a_data = load_strict_yaml(target_dir / "argocd-application.yaml")
sources = a_data.get("spec", {}).get("sources", [])
def repo_owner(url):
    m = re.match(r"^(?:https?://(?:www\.)?github\.com/|git@github\.com:|ssh://git@github\.com/)([^/]+)/", str(url).strip(), re.I)
    return m.group(1).lower() if m else None

assert any(repo_owner(src.get("repoURL", "")) == user_gh.lower() for src in sources if isinstance(src, dict)), (
    f"argocd-application.yaml debe apuntar al Fork de {user_gh} (repoURL: https://github.com/{user_gh}/...)"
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

pendientes = []

readme_txt = (target_dir / "README.md").read_text(encoding="utf-8")
lineas = readme_txt.splitlines()
respuestas = []
for i, linea in enumerate(lineas):
    m = re.search(r"\*Tu respuesta:\*(.*)", linea)
    if not m:
        continue
    resto = m.group(1).strip()
    if not resto:
        # la respuesta puede empezar en la línea siguiente
        siguiente = next((x.strip() for x in lineas[i + 1:] if x.strip()), "")
        if not re.match(r"^(#|\d+\.\s|[-*]\s+\*Tu respuesta:\*)", siguiente):
            resto = siguiente
    respuestas.append(resto)
vacias = [r for r in respuestas if r in {"", "..."}]
if len(respuestas) < 4 or vacias:
    pendientes.append(f"README.md: {4 - min(len(respuestas), 4) + len(vacias)} de las 4 respuestas de arquitectura sin completar ('...')")

bitacora_txt = (target_dir / "bitacora.md").read_text(encoding="utf-8")
if not bitacora_txt.strip():
    pendientes.append("bitacora.md está vacía")
else:
    # un campo pendiente es una línea de lista que termina en el marcador `...` de la plantilla
    campos = len(re.findall(r"^\s*(?:[-*]|\d+\.)\s.*`\.\.\.`\s*$", bitacora_txt, re.M))
    if campos:
        pendientes.append(f"bitacora.md: {campos} campo(s) sin completar ('`...`')")

evidencias_dir = target_dir / "evidencias"
exts = {".png", ".jpg", ".jpeg", ".webp"}
imgs = [p for p in evidencias_dir.glob("*") if p.suffix.lower() in exts] if evidencias_dir.exists() else []
if imgs:
    print(f"✅ Evidencias encontradas ({len(imgs)}): {', '.join(p.name for p in imgs)}")
stems = {p.stem for p in imgs}
faltan = [n for n in ("sello-capitan-k8s", "argocd-synced") if n not in stems]
if faltan:
    pendientes.append(f"evidencias/: faltan las capturas obligatorias {', '.join(faltan)} (.png/.jpg)")

if pendientes:
    for p in pendientes:
        print(f"{'⚠️  Aviso' if modo == 'borrador' else '❌ Falta'}: {p}")
    if modo != "borrador":
        print("Completa lo anterior antes de entregar (o usa --borrador mientras trabajas).")
        sys.exit(1)
PYEOF

helm lint "$REPO_ROOT/proyecto-final/chart/kubecafe-express"
helm template kubecafe "$REPO_ROOT/proyecto-final/chart/kubecafe-express" -f "$TARGET_DIR/mi-sucursal.yaml" >/dev/null
echo "✅ Helm Chart válido con mi-sucursal.yaml"

if [[ "$MODO" == "borrador" ]]; then
  echo "✅ Borrador válido. Antes de entregar corre sin --borrador."
else
  echo "🏆 ¡Validación completada! Listo para abrir tu PR en aportes-comunidad/."
fi
