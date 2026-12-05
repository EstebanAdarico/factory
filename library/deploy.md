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
| **Railway (plan Hobby)** | Bloquea el SMTP saliente: correo por API HTTP (Resend). Sin Backups automáticos en Hobby: `pg_dump` desde la Console antes de cambios que toquen datos. *Origen:* DinoDentis. |
| **Render** | Equivalente con `render.yaml` (Blueprint con servicio Docker + Render Postgres). |
| **VPS** | Mismo Dockerfile + Caddy/Nginx con HTTPS delante. |

La URL de la BD llega como `postgres://` o `postgresql://` → normalizar a `postgresql+psycopg://` (`snippets/fastapi_config.py`).

## Checklist antes del primer deploy
- [ ] `APP_USER` / `APP_PASSWORD` definidos si hay datos sensibles
- [ ] `.env.example` al día; ningún secreto en el repo
- [ ] Migraciones corren solas al arrancar
- [ ] Health check responde con la BD real
- [ ] Carga inicial de datos por endpoint de subida, no copiando archivos al servidor

## Respaldos de Postgres propios (`pg_dump`/`pg_restore`)
*Cuándo:* la base de producción es la fuente de verdad (datos que no se pueden regenerar). Hazlo **antes** de cualquier migración que toque columnas.
- Respaldo en formato custom (`pg_dump --format=custom`), nombre con fecha UTC, fuera del repo (`backups/` y `*.dump` en `.gitignore` **y** `.dockerignore`). Escríbelo como `.partial`, compruébalo con `pg_restore --list` y solo entonces publícalo.
- Nada de descargar la base por HTTP.
- Restauración: el destino sale de su propia variable (nunca reutiliza `DATABASE_URL`), rechaza hosts remotos sin una bandera explícita y pide escribir el nombre de la base. `--clean --if-exists --no-owner --no-privileges`.
- **Todo o nada de verdad:** con `pg_restore --dbname` usa `--single-transaction`. Si restauras por tubería (`pg_restore --file=- | psql`), ojo: `psql --single-transaction` hace **COMMIT al recibir EOF**, así que si el padre muere se confirma una restauración a medias. Emite `BEGIN;`/`COMMIT;` dentro del flujo (`pg_restore --single-transaction --file=-`), `psql` con `ON_ERROR_STOP=1` y sin `--single-transaction`, y mata a los hijos ante cualquier `BaseException`. Pruébalo cortando el flujo antes del COMMIT contra una base real.
- **Versiones:** `pg_dump` ≥ versión mayor del servidor de origen. `pg_restore` 17+ escribe `SET transaction_timeout = 0;`, que un servidor 16 rechaza: usa un cliente de la misma versión que el destino, o filtra solo los `SET` desconocidos del preámbulo (el `BEGIN;` va antes que ellos).
- *Origen:* almacen T5.

## Contenedores Node en Alpine
- **sharp + texto (marca de agua con SVG `<text>`):** Alpine no trae fuentes; en local funciona y en producción sale vacío o con cuadros. `apk add font-dejavu`, `font-family` con DejaVu primero, y compruébalo generando una imagen **dentro** del contenedor. *Origen:* DinoDentis.

## DNS en Cloudflare con servicios externos
*Origen:* DinoDentis.
- Registros de verificación de terceros (Resend, Railway, Search Console) en **nube gris (DNS only)**: un CNAME proxied oculta su MX/TXT y no verifica.
- **Resend** con "Auto configure" (autorización de un solo uso) crea `send` y `rsend` como **CNAME** a `*.forge.rmta.net` + TXT `resend._domainkey`; el MX y el SPF de `send` llegan por el CNAME. Comprobar: `dig send.<dominio> MX` y `TXT` → MX de feedback y `v=spf1 ...`. API key con permiso **solo de envío** y limitada al dominio; borra la de "Onboarding".
- Comprobar contra el servidor autoritativo (`dig ... @<ns>.ns.cloudflare.com`) evita la caché negativa del resolvedor.
