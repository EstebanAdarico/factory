#!/usr/bin/env bash
# Utilidades compartidas de la fábrica
set -euo pipefail
ROOT="$(git -C "$(dirname "${BASH_SOURCE[0]}")" rev-parse --show-toplevel)"
RUNS="$ROOT/factory/runs"
WT="$ROOT/.worktrees"
log() { # log <run_id> <evento> [detalle]
  printf '{"ts":"%s","run":"%s","event":"%s","detail":%s}\n' \
    "$(date -Iseconds)" "$1" "$2" "$(printf '%s' "${3:-}" | python3 -c 'import json,sys;print(json.dumps(sys.stdin.read()))')" \
    >> "$RUNS/$1/log.jsonl"
}
# Quita el worktree y la rama de una tarea ya mergeada. Si el worktree se creó en otro entorno
# (contenedor /workspace vs. host), git no lo reconoce por ruta: se borra la carpeta y se hace prune.
cleanup_worktree() { # cleanup_worktree <run_id>
  git -C "$ROOT" worktree remove "$WT/$1" 2>/dev/null || { rm -rf "${WT:?}/$1"; git -C "$ROOT" worktree prune; }
  git -C "$ROOT" branch -q -d "factory/$1"
}
json_get() { python3 -c 'import json,sys;print(json.load(open(sys.argv[1])).get(sys.argv[2],""))' "$1" "$2"; }
