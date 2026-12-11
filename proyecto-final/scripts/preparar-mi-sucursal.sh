#!/usr/bin/env bash
set -euo pipefail

REPO_ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)"
USER_GH="${1:-}"
OUT_DIR_OVERRIDE="${2:-}"

if [[ -z "$USER_GH" ]]; then
  echo "Uso: $0 <TU-USUARIO-GITHUB> [directorio-salida-opcional]"
  exit 1
fi

if [[ ! "$USER_GH" =~ ^[A-Za-z0-9]([A-Za-z0-9-]{0,37}[A-Za-z0-9])?$ ]]; then
  echo "❌ Usuario de GitHub inválido: '$USER_GH' (solo letras, números y guiones)."
  exit 1
fi

TARGET_DIR="${OUT_DIR_OVERRIDE:-$REPO_ROOT/aportes-comunidad/soluciones-retos/$USER_GH/proyecto-final}"

PYTHON_BIN=""
for py in python3 python; do
  if command -v "$py" >/dev/null 2>&1 && "$py" -c "import sys" >/dev/null 2>&1; then
    PYTHON_BIN="$py"
    break
  fi
done
if [[ -z "$PYTHON_BIN" ]]; then
  echo "❌ Se requiere Python 3 (python3 o python) para generar los archivos."
  exit 1
fi

"$PYTHON_BIN" - "$REPO_ROOT" "$USER_GH" "$TARGET_DIR" "$OUT_DIR_OVERRIDE" <<'PYEOF'
import json
import pathlib
import sys

repo_root = pathlib.Path(sys.argv[1])
user_gh = sys.argv[2]
target_dir = pathlib.Path(sys.argv[3])
has_override = bool(sys.argv[4])

asistentes_path = repo_root / "asistentes.json"
data = json.loads(asistentes_path.read_text(encoding="utf-8"))

match = None
for item in data:
    if item.get("github", "").lower() == user_gh.lower():
        match = item
        break

if match:
    owner_github = match["github"]
    owner_name = match.get("nombre") or owner_github
    owner_role = (match.get("rol") or "Tripulante Cloud Native").replace("<br>", " · ")
    owner_rank = match.get("rango") or "🧭 Tripulante"
    owner_xp = int(match.get("puntos") or 0)
    owner_motivation = match.get("motivacion") or "Aprender Kubernetes con laboratorios reales."
    print(f"✅ Perfil encontrado en asistentes.json: {owner_name} (@{owner_github}) | {owner_rank} | {owner_xp} XP")
else:
    print(f"ℹ️  @{user_gh} no está aún en asistentes.json. Usando perfil base (puedes editar mi-sucursal.yaml).")
    owner_github = user_gh
    owner_name = user_gh
    owner_role = "Tripulante Cloud Native Medellín"
    owner_rank = "⚓ Aspirante a Capitán K8s"
    owner_xp = 0
    owner_motivation = "Dominar Docker, Kubernetes y GitOps con Argo CD."

retos_dir = repo_root / "aportes-comunidad" / "soluciones-retos" / owner_github
completed = []
if retos_dir.exists():
    for child in sorted(retos_dir.iterdir()):
        if child.is_dir() and child.name.startswith("semana-"):
            completed.append(child.name)

completed_str = ",".join(completed)
print(f"📚 Semanas detectadas en aportes-comunidad: {completed_str or 'ninguna todavía'}")

target_dir.mkdir(parents=True, exist_ok=True)
(target_dir / "evidencias").mkdir(parents=True, exist_ok=True)
(target_dir / "evidencias" / ".gitkeep").write_text("", encoding="utf-8")

def yaml_quote(val: str) -> str:
    return json.dumps(val, ensure_ascii=False)

mi_sucursal = f"""# ☕ Configuración personalizada de KubeCafé Express para @{owner_github}
participant:
  ownerGithub: {yaml_quote(owner_github)}
  ownerName: {yaml_quote(owner_name)}
  ownerRole: {yaml_quote(owner_role)}
  ownerRank: {yaml_quote(owner_rank)}
  ownerXp: {owner_xp}
  ownerMotivation: {yaml_quote(owner_motivation)}
  completedWeeks: {yaml_quote(completed_str)}
  cafeName: {yaml_quote(f"KubeCafé by {owner_github}")}
  city: "Medellín"
  signatureDrink: "Tinto Especial"

barista:
  replicaCount: 1
  # Descomenta si usas Harbor Registry (Misión 3 en iximiuz Labs / multi-nodo):
  # image:
  #   repository: "harbor.local:30002/kubecafe/kubecafe-barista"

# Descomenta caja y mostrador si usas Harbor Registry (Misión 3):
# caja:
#   image:
#     repository: "harbor.local:30002/kubecafe/kubecafe-caja"
# mostrador:
#   image:
#     repository: "harbor.local:30002/kubecafe/kubecafe-mostrador"

networkPolicy:
  enabled: true

pdb:
  enabled: true
  minAvailable: 1

# Bonus Producción (+100 XP) — Observabilidad con Prometheus + Grafana:
# ⚠️ Descomenta SOLO después de instalar kube-prometheus-stack (requiere el CRD ServiceMonitor)
# monitoring:
#   serviceMonitor:
#     enabled: true
#     interval: "15s"
"""
(target_dir / "mi-sucursal.yaml").write_text(mi_sucursal, encoding="utf-8")

argo_app = f"""apiVersion: argoproj.io/v1alpha1
kind: Application
metadata:
  name: kubecafe-{owner_github.lower()}
  namespace: argocd
  finalizers:
    - resources-finalizer.argocd.argoproj.io
spec:
  project: kubecafe-project
  sources:
    - repoURL: https://github.com/{owner_github}/Fundamentos-Kubernetes.git
      targetRevision: main
      path: proyecto-final/chart/kubecafe-express
      helm:
        releaseName: kubecafe
        valueFiles:
          - $values/aportes-comunidad/soluciones-retos/{owner_github}/proyecto-final/mi-sucursal.yaml
    - repoURL: https://github.com/{owner_github}/Fundamentos-Kubernetes.git
      targetRevision: main
      ref: values
  destination:
    server: https://kubernetes.default.svc
    namespace: kubecafe-express
  syncPolicy:
    automated:
      prune: true
      selfHeal: true
    syncOptions:
      - CreateNamespace=true
"""
(target_dir / "argocd-application.yaml").write_text(argo_app, encoding="utf-8")

readme = f"""# 🎓 Proyecto Final KubeCafé Express — @{owner_github}

- **Participante:** {owner_name} (`@{owner_github}`)
- **Sucursal:** `KubeCafé by {owner_github}`
- **Rango previo:** {owner_rank} ({owner_xp} XP)
- **Semanas completadas:** `{completed_str or "en curso"}`

## 🧠 Bitácora Técnica (Respuestas de Arquitectura)

1. **¿Por qué usamos `StatefulSet` + `StorageClass` dinámico para PostgreSQL en lugar de un `Deployment` con `emptyDir`?**
   - *Tu respuesta:* ...

2. **¿Cómo protegiste la base de datos con `NetworkPolicy` (Zero Trust)?**
   - *Tu respuesta:* ...

3. **¿Qué ocurrió cuando borraste `pod/kubecafe-bodega-db-0` y por qué no se perdieron los pedidos?**
   - *Tu respuesta:* ...

4. **¿Qué demostraste con `Auto-Sync` y `Self-Heal` en Argo CD desde tu Fork?**
   - *Tu respuesta:* ...

## 📸 Evidencias
- `evidencias/sello-capitan-k8s.png` *(Captura del Modo Certificado en KubeCafé Express)*
- `evidencias/argocd-synced.png` *(Captura de Argo CD en estado `Synced & Healthy`)*
"""
(target_dir / "README.md").write_text(readme, encoding="utf-8")

bitacora_tpl = (repo_root / "proyecto-final" / "bitacora.md").read_text(encoding="utf-8")
bitacora_user = bitacora_tpl.replace("TU-USUARIO-GITHUB", owner_github).replace("<Tu Nombre>", owner_name)
(target_dir / "bitacora.md").write_text(bitacora_user, encoding="utf-8")

bonus_tpl = {
    "social_post_url": "",
    "video_demo_url": "",
    "peer_review_url": "",
    "contribucion_pr_url": ""
}
(target_dir / "comunidad-bonus.json").write_text(
    json.dumps(bonus_tpl, indent=2, ensure_ascii=False) + "\n",
    encoding="utf-8",
)

def env_line(k: str, v: str) -> str:
    clean = str(v).replace("\r", " ").replace("\n", " ").replace('"', '\\"')
    return f'{k}="{clean}"'

compose_env = "\n".join([
    "# Generado automáticamente por preparar-mi-sucursal.sh (ignorado por .gitignore)",
    env_line("CAFE_NAME", f"KubeCafé by {owner_github}"),
    env_line("CITY", "Medellín"),
    env_line("OWNER_GITHUB", owner_github),
    env_line("OWNER_NAME", owner_name),
    env_line("OWNER_ROLE", owner_role),
    env_line("OWNER_RANK", owner_rank),
    env_line("OWNER_XP", str(owner_xp)),
    env_line("OWNER_MOTIVATION", owner_motivation),
    env_line("COMPLETED_WEEKS", completed_str),
    env_line("SIGNATURE_DRINK", "Tinto Especial"),
]) + "\n"

if not has_override:
    (repo_root / "proyecto-final" / ".env").write_text(compose_env, encoding="utf-8")
    print(f"🐳 Perfil local para Docker Compose guardado en: {repo_root / 'proyecto-final' / '.env'}")

print(f"🎉 Archivos generados en: {target_dir}")
PYEOF
