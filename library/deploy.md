# Despliegue

## Un solo servicio (API + web)
*Cuándo:* app interna o pequeña. *Origen:* almacen.
- `Dockerfile` multi-etapa: Node compila la web → Python la sirve con FastAPI junto a la API → `snippets/Dockerfile.fullstack` + `snippets/fastapi_main.py`.
- Mismo dominio → sin CORS. `CORS_ORIGINS` solo si la web vive en otro dominio.
- Al arrancar: `alembic upgrade head` y luego uvicorn con `--proxy-headers`, puerto `${PORT}`.
- `GET /api/health` (comprueba la BD) como health check del proveedor.

## Proveedores
| | Notas |
|---|---|
| **Railway** | `railway.json` (`snippets/`) con build por Dockerfile y health check. Postgres por referencia `DATABASE_URL=${{Postgres.DATABASE_URL}}`. El trial vence: confirmar plan antes de prometer fecha. |
| **Render** | Equivalente con `render.yaml` (Blueprint con servicio Docker + Render Postgres). |
| **VPS** | Mismo Dockerfile + Caddy/Nginx con HTTPS delante. |

La URL de la BD llega como `postgres://` o `postgresql://` → normalizar a `postgresql+psycopg://` (`snippets/fastapi_config.py`).

## Checklist antes del primer deploy
- [ ] `APP_USER` / `APP_PASSWORD` definidos si hay datos sensibles
- [ ] `.env.example` al día; ningún secreto en el repo
- [ ] Migraciones corren solas al arrancar
- [ ] Health check responde con la BD real
- [ ] Carga inicial de datos por endpoint de subida, no copiando archivos al servidor
