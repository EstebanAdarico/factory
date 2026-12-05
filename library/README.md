# 📚 Library — lo aprendido en cada proyecto

Patrones probados en proyectos reales, listos para reutilizar. **Los agentes de la fábrica la consultan** (spec-writer, builder y revisor de seguridad) cuando una tarea toca su área.

| Archivo | Cubre |
|---|---|
| [quality.md](quality.md) | Definición de "terminado" para cualquier feature |
| [security.md](security.md) | Autenticación, datos sensibles, subidas, secretos |
| [backend.md](backend.md) | FastAPI + SQLAlchemy + Alembic, capas, errores, tests, concurrencia, retención de datos, integraciones (WhatsApp, correo, Calendar, Google) |
| [frontend.md](frontend.md) | React + Vite + Tailwind, contrato de datos, filtros en la URL, impresión |
| [data-import.md](data-import.md) | Importar Excel de terceros sin romperse |
| [deploy.md](deploy.md) | Docker de un solo servicio, Railway/Render/VPS |
| [seo.md](seo.md) | Checklist para webs públicas, pre-render de SPA y pasos tras publicar |
| [tooling.md](tooling.md) | Worktrees, tests, capturas y trampas de la shell |
| `snippets/` | Código listo para copiar (cada archivo dice de dónde salió) |

## Reglas
- **Solo patrones genéricos.** Nada de datos de clientes, nombres, RUC, credenciales ni reglas de negocio de un proyecto concreto.
- Cada patrón dice **cuándo usarlo** y **de qué proyecto salió** (para ir a ver el original si hace falta).
- La `library` de un proyecto la sobrescribe `setup.sh --update`: no la edites dentro del proyecto. Lo aprendido se anota en `factory/lessons.md` del proyecto (y el aprobador deja `factory/runs/<id>/lessons.md`); de ahí se destilan a la library de la fábrica.
- Lo que choque con el `brain/` del proyecto: **manda el brain**.
