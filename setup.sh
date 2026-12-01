#!/usr/bin/env bash
# Instala o actualiza la Software Factory en un proyecto (repo git).
#   ./setup.sh /ruta/a/mi-proyecto            instala: copia todo, sin pisar nada que ya exista
#   ./setup.sh --update /ruta/a/mi-proyecto   actualiza: reemplaza el núcleo de la fábrica y la library
#                                             (NUNCA toca brain/, tareas, runs, compose ni el código del proyecto)
set -euo pipefail
SRC="$(cd "$(dirname "$0")" && pwd)"
MODE=install
[[ "${1:-}" == "--update" ]] && { MODE=update; shift; }
DST="${1:?Uso: ./setup.sh [--update] /ruta/a/mi-proyecto}"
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

# Núcleo de la fábrica: se puede reemplazar siempre (el proyecto no lo edita)
CORE=(.claude/skills/factory factory/bin factory/install factory/README.md library docker/factory.Dockerfile)

if [[ "$MODE" == update ]]; then
  echo "🏭 Actualizando la fábrica en $DST"
  for f in "$SRC"/.claude/agents/factory-*.md; do sync ".claude/agents/$(basename "$f")"; done
  for rel in "${CORE[@]}"; do sync "$rel"; done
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
[[ -e "$DST/compose.yml" ]] && echo "  · ya existe compose.yml, no se toca" || { cp "$SRC/compose.yml" "$DST/compose.example.yml"; echo "  + compose.example.yml"; }

GI="$DST/.gitignore"
for line in ".worktrees/" "factory/runs/*" "!factory/runs/.gitkeep"; do
  grep -qxF "$line" "$GI" 2>/dev/null || echo "$line" >> "$GI"
done

cat <<EOF

✓ Listo. Ahora te toca a ti (paso humano, a propósito):
  1. cd $DST && factory/install/install.sh      # activa el guardián y los permisos
  2. Rellena brain/ (sobre todo architecture.md, product.md y risk-policy.md)
  3. git add -A && git commit -m "Añadir Software Factory"
  4. claude   →   /factory "tu primera tarea"
  Más adelante, para traer mejoras de la fábrica:  $SRC/setup.sh --update $DST
EOF
