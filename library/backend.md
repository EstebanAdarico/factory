# Backend (FastAPI + PostgreSQL)

## Stack probado
Python 3.12+, FastAPI, SQLAlchemy 2 (tipado con `Mapped[]`), Alembic, psycopg 3, pytest contra Postgres real. *Origen:* almacen.

## Capas
| Carpeta | Hace | No hace |
|---|---|---|
| `models.py` | Tablas ORM | Lógica |
| `importer/` | Archivo externo → BD, **idempotente** | Reglas de negocio |
| `engine/` | Cálculo de negocio en **funciones puras** (sin BD), testeables con datos en memoria | E/S |
| `services/` | Orquestan BD + engine; arman el contrato del frontend | HTTP |
| `api/routes.py` | Endpoints bajo `/api`, validación, códigos HTTP | SQL directo |

## Esquema
- **Solo Alembic** (`alembic upgrade head` al arrancar el contenedor). Nunca `create_all` fuera de los tests.
- Datos que se recrean en cada importación (catálogos) → las tablas que los referencian van **sin FK** a ellos y validan al usar.
- Lo que el usuario edita en la web vive en **tablas propias** que la reimportación no toca, y se vuelve a aplicar después de importar (**la web manda sobre el archivo**).
- Altas automáticas con `INSERT … ON CONFLICT DO NOTHING` para no pisar lo editado a mano.

## Errores que el usuario entiende
- `422` validación con mensaje concreto ("Fila 12: cantidad inválida"), `409` conflicto ("El documento X ya existe; el siguiente libre es Y"), `404` con el recurso.
- Mensajes en el idioma del usuario final, no del programador.

## Rendimiento
- Snapshot pesado de solo lectura (ej. `GET /api/bootstrap`) **cacheado con una versión** que cambia cuando cambian los datos de origen; lo editable se lee aparte para no invalidar el caché.
- `GZipMiddleware` para respuestas grandes.

## Tests
- pytest con `TEST_DATABASE_URL` (Postgres real, esquema creado con las migraciones).
- Fixtures pequeñas construidas en código; el archivo real solo en un test marcado que se salta si no existe.
- El engine con tests unitarios puros, sin BD.

## Valores de ejemplo mientras falta el dato real
- Si un dato aún no llega (ej. lista de precios), calcular ejemplos **deterministas** al vuelo (`zlib.crc32` del código), **nunca persistirlos**, marcarlos `source='ejemplo'` y avisar en la UI. Con dato real no se mezclan.
