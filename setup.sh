#!/usr/bin/env bash
# Instala o actualiza la Software Factory en un proyecto (repo git).
#   ./setup.sh /ruta/a/mi-proyecto            instala: copia todo, sin pisar nada que ya exista
#   ./setup.sh --local /ruta/a/mi-proyecto    instala SOLO EN LOCAL: igual, pero nada de la fábrica entra en git
#                                             (se ignora en .git/info/exclude, que no se sube)
#   ./setup.sh --update /ruta/a/mi-proyecto   actualiza: reemplaza el núcleo de la fábrica y la library
#                                             (NUNCA toca brain/, tareas, runs, compose ni el código del proyecto;
#                                             vale igual para instalaciones normales y --local)
set -euo pipefail
SRC="$(cd "$(dirname "$0")" && pwd)"
MODE=install
case "${1:-}" in
  --update) MODE=update; shift ;;
  --local)  MODE=local;  shift ;;
esac
DST="${1:?Uso: ./setup.sh [--update|--local] /ruta/a/mi-proyecto}"
DST="$(cd "$DST" && pwd)"
git -C "$DST" rev-parse --show-toplevel >/dev/null 2>&1 || { echo "✗ $DST no es un repo git (haz git init y un primer commit)"; exit 1; }
[[ "$DST" == "$SRC" ]] && { echo "✗ origen y destino son la misma carpeta"; exit 1; }

copy() { # copy <ruta relativa>: copia sin pisar lo que ya existe
  local rel="$1"
  if [[ -e "$DST/$rel" ]]; then echo "  · ya existe, no se toca: $rel"; return; fi
  mkdir -p "$DST/$(dirname "$rel")"
  cp -r "$SRC/$rel" "$DST/$rel"
  echo "  + $rel"
}

sync() { # sync <ruta relativa>: reemplaza (carpetas con --delete: borra lo que ya no está en la fábrica)
  local rel="$1"
  mkdir -p "$DST/$(dirname "$rel")"
  if [[ -d "$SRC/$rel" ]]; then rsync -a --delete --exclude '__pycache__' "$SRC/$rel/" "$DST/$rel/"
  else rsync -a "$SRC/$rel" "$DST/$rel"; fi
  echo "  ↻ $rel"
}

claude_block() { # inserta o reemplaza el bloque de la fábrica en CLAUDE.md, sin tocar el resto
  python3 - "$SRC/factory/install/CLAUDE.block.md" "$DST/CLAUDE.md" <<'PY'
import re, sys
from pathlib import Path
block = Path(sys.argv[1]).read_text().strip() + "\n"
dst = Path(sys.argv[2])
text = dst.read_text() if dst.exists() else ""
pat = re.compile(r"<!-- factory:start.*?<!-- factory:end -->\n?", re.S)
if pat.search(text):
    new = pat.sub(lambda _: block, text)
else:
    new = (text.rstrip() + "\n\n" if text.strip() else "") + block
if new != text:
    dst.write_text(new)
    print("  ↻ CLAUDE.md (bloque de la fábrica)")
PY
}

lessons_inbox() { # bandeja de lecciones del proyecto: se crea una vez y es del proyecto
  [[ -e "$DST/factory/lessons.md" ]] && return
  mkdir -p "$DST/factory"; cp "$SRC/factory/install/lessons.md" "$DST/factory/lessons.md"; echo "  + factory/lessons.md"
}

# Núcleo de la fábrica: se puede reemplazar siempre (el proyecto no lo edita)
CORE=(.claude/skills/factory factory/bin factory/install factory/README.md library docker/factory.Dockerfile)

if [[ "$MODE" == update ]]; then
  echo "🏭 Actualizando la fábrica en $DST"
  for f in "$SRC"/.claude/agents/factory-*.md; do sync ".claude/agents/$(basename "$f")"; done
  for rel in "${CORE[@]}"; do sync "$rel"; done
  # CLAUDE.md en git y sin bloque = instalación --local que no lo tocó: seguir sin tocarlo
  if git -C "$DST" ls-files --error-unmatch CLAUDE.md >/dev/null 2>&1 && ! grep -q "<!-- factory:start" "$DST/CLAUDE.md"; then
    echo "  · CLAUDE.md está en git y sin bloque de la fábrica (instalación local): no se toca"
  else
    claude_block
  fi
  lessons_inbox
  if [[ -f "$DST/.claude/hooks/factory-guard.py" ]] && ! cmp -s "$SRC/factory/install/factory-guard.py" "$DST/.claude/hooks/factory-guard.py"; then
    echo "  ⚠ El guardián cambió. Actívalo tú (paso humano):"
    echo "      install -m 755 $DST/factory/install/factory-guard.py $DST/.claude/hooks/factory-guard.py"
  fi
  echo
  echo "✓ Listo. Revisa con: git -C $DST diff --stat   (brain/, tareas y código del proyecto no se tocaron)"
  exit 0
fi

echo "🏭 Instalando la fábrica en $DST"
for f in "$SRC"/.claude/agents/factory-*.md; do copy ".claude/agents/$(basename "$f")"; done
for rel in "${CORE[@]}"; do copy "$rel"; done
copy factory/runs
copy factory/tasks
copy brain
# Si CLAUDE.md ya está en git, en modo local no se toca (el bloque de la fábrica acabaría en el repo)
CLAUDE_TRACKED=0
git -C "$DST" ls-files --error-unmatch CLAUDE.md >/dev/null 2>&1 && CLAUDE_TRACKED=1
if [[ "$MODE" == local && "$CLAUDE_TRACKED" == 1 ]]; then
  echo "  ⚠ CLAUDE.md ya está en git: no se le añade el bloque de la fábrica. Si lo quieres, pégalo a mano desde:"
  echo "      $SRC/factory/install/CLAUDE.block.md"
  lessons_inbox
else
  claude_block; lessons_inbox
fi
if [[ -e "$DST/compose.yml" || -e "$DST/compose.example.yml" ]]; then
  echo "  · ya existe compose.yml o compose.example.yml, no se toca"
else
  cp "$SRC/compose.example.yml" "$DST/compose.example.yml"; echo "  + compose.example.yml"
fi

if [[ "$MODE" == local ]]; then
  # Solo local: todo lo de la fábrica va a .git/info/exclude (vale para todos los worktrees y no se sube)
  EX="$(git -C "$DST" rev-parse --git-common-dir)"; [[ "$EX" = /* ]] || EX="$DST/$EX"; EX="$EX/info/exclude"
  mkdir -p "$(dirname "$EX")"
  LOCAL_IGNORES=(/.claude/agents/factory-*.md /.claude/hooks /.claude/settings.json /.claude/skills
                 /brain /factory /library /compose.example.yml /docker /.worktrees)
  [[ "$CLAUDE_TRACKED" == 0 ]] && LOCAL_IGNORES+=(/CLAUDE.md)
  for line in "${LOCAL_IGNORES[@]}"; do grep -qxF "$line" "$EX" 2>/dev/null || echo "$line" >> "$EX"; done
  echo "  + .git/info/exclude (la fábrica queda fuera de git)"
  for rel in .claude/settings.json docker; do
    if [[ -n "$(git -C "$DST" ls-files -- "$rel")" ]]; then
      echo "  ⚠ $rel ya está en git: el exclude no lo oculta; revisa que no subas cambios de la fábrica ahí"
    fi
  done
  STEP3="3. (modo local) no hay nada que commitear: la fábrica queda fuera de git"
else
  GI="$DST/.gitignore"
  for line in ".worktrees/" "factory/runs/*" "!factory/runs/.gitkeep"; do
    grep -qxF "$line" "$GI" 2>/dev/null || echo "$line" >> "$GI"
  done
  STEP3='3. git add -A && git commit -m "Añadir Software Factory"'
fi

cat <<EOF

✓ Listo. Ahora te toca a ti (paso humano, a propósito):
  1. cd $DST && factory/install/install.sh      # activa el guardián y los permisos
  2. Rellena brain/ (sobre todo architecture.md, product.md y risk-policy.md)
  $STEP3
  4. claude   →   /factory "tu primera tarea"
  Más adelante, para traer mejoras de la fábrica:  $SRC/setup.sh --update $DST
EOF
