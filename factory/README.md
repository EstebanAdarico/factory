# Software Factory (Claude Code)

Entra una tarea → sale código mergeado (o una rama esperando tu aprobación). Cada paso deja rastro en `factory/runs/<id>/`.

```
entrada ─► spec-writer ─► builder (TDD) ─► 4 revisores en paralelo ─► aprobador ─► compuerta ─► merge.sh
 intake.sh   (Opus)        (Opus, worktree)   seguridad · UX · UI        (Opus)      (Opus)     ├─ auto: merge a main
                ▲                              (Sonnet)    (Sonnet) · código (Haiku)      │      └─ humano: approve.sh
                └─────────────── brain/ (memoria) ◄───── feedback (máx. 3 vueltas) ◄──────┘
```

| Tipo de paso | Piezas |
|---|---|
| **Código** (determinista) | `bin/intake.sh`, `bin/merge.sh` (con red de seguridad propia), hook `factory-guard` |
| **Agentes** | `.claude/agents/factory-*.md` |
| **Humano** | `bin/approve.sh` (los agentes no pueden ejecutarlo) |

## Instalación (una vez)
1. Activa el hook y los permisos: `factory/install/install.sh`
2. Rellena `brain/` con tu proyecto (sobre todo `architecture.md` y `risk-policy.md`).
3. La fábrica trabaja sobre **este** repo. Para usarla en otro, copia `.claude/`, `brain/` y `factory/` a ese repo.

## Uso
- Interactivo: dentro de `claude`, ejecuta `/factory "el botón de login no responde en móvil"`
- En paralelo (headless): `factory/bin/run.sh "tarea 1"`, `factory/bin/run.sh "tarea 2"`, …
- Desde un archivo (log de error, issue copiada): `factory/bin/run.sh --file error.txt`
- Estado: `factory/bin/status.sh`
- Aprobar o rechazar: `factory/bin/approve.sh <id>` / `factory/bin/approve.sh <id> --reject`

## Auditoría por tarea (`factory/runs/<id>/`)
`input.md` · `spec.md` · `build.md` · `reviews/*.json` · `feedback.md` · `approval.json` · `gate.json` · `log.jsonl` · `session.log`
