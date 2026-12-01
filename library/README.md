# 📚 Library — lo aprendido en cada proyecto

Patrones probados en proyectos reales, listos para reutilizar. **Los agentes de la fábrica la consultan** (spec-writer, builder y revisor de seguridad) cuando una tarea toca su área.

| Archivo | Cubre |
|---|---|
| [security.md](security.md) | Autenticación, datos sensibles, subidas, secretos |
| [backend.md](backend.md) | FastAPI + SQLAlchemy + Alembic, capas, errores, tests |
| [frontend.md](frontend.md) | React + Vite + Tailwind, contrato de datos, filtros en la URL, impresión |
| [data-import.md](data-import.md) | Importar Excel de terceros sin romperse |
| [deploy.md](deploy.md) | Docker de un solo servicio, Railway/Render/VPS |
| [seo.md](seo.md) | Checklist para webs públicas |
| `snippets/` | Código listo para copiar (cada archivo dice de dónde salió) |

## Reglas
- **Solo patrones genéricos.** Nada de datos de clientes, nombres, RUC, credenciales ni reglas de negocio de un proyecto concreto.
- Cada patrón dice **cuándo usarlo** y **de qué proyecto salió** (para ir a ver el original si hace falta).
- La `library` de un proyecto la sobrescribe `setup.sh --update`: no la edites dentro del proyecto. Lo nuevo se cosecha en el taller (`/cosechar`).
- Lo que choque con el `brain/` del proyecto: **manda el brain**.
