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
- Para traducir los 422 de FastAPI, conserva la forma (`detail` = lista `{loc,msg,type}`) y cambia solo `msg`. El manejador **nunca** puede dar 500: sanea los `str` que devuelve (un surrogate suelto `\ud800` rompe `JSONResponse`), convierte a JSON lo que no lo sea y envuelve la traducción en `try/except` con un mensaje genérico.

## Rendimiento
- Snapshot pesado de solo lectura (ej. `GET /api/bootstrap`) **cacheado con una versión** que cambia cuando cambian los datos de origen; lo editable se lee aparte para no invalidar el caché.
- `GZipMiddleware` para respuestas grandes.

## Tests
- pytest con `TEST_DATABASE_URL` (Postgres real, esquema creado con las migraciones).
- Fixtures pequeñas construidas en código; el archivo real solo en un test marcado que se salta si no existe.
- El engine con tests unitarios puros, sin BD.
- Carreras: fixture que da **una sesión por petición** (si `client` comparte sesión, las carreras nunca aparecen) y un `TestClient` por hilo. Para que sea determinista, el test toma el mismo `pg_advisory_xact_lock` en otra sesión, comprueba con `thread.join(0.5)` que la petición espera, escribe y suelta.
- Dos suites a la vez contra la **misma** base de tests se interbloquean o se pisan: ejecutarlas en serie (o una base por proceso).
- **Reloj inyectado:** una regla que depende de "ahora" en una zona horaria (p. ej. rechazar una hora ya pasada hoy) se prueba inyectando el reloj, nunca con un `skip` según la hora real (la suite da resultados distintos según cuándo corre). *Origen:* DinoDentis.
- **Rate limiter:** al sacar una ruta nueva del limitador de un endpoint que comparte prefijo, restringe el `skip` a método + ruta exactos y añade un test de que la ruta pública sigue dando 429. *Origen:* DinoDentis.

## Valores de ejemplo mientras falta el dato real
- Si un dato aún no llega (ej. lista de precios), calcular ejemplos **deterministas** al vuelo (`zlib.crc32` del código), **nunca persistirlos**, marcarlos `source='ejemplo'` y avisar en la UI. Con dato real no se mezclan.

## Concurrencia en escrituras que dependen de lo leído
*Cuándo:* stock, correlativos, saldos: leer → decidir → escribir.
- Serializar con `pg_advisory_xact_lock(<clave>)` **antes** de leer; se libera solo en commit/rollback. Una sola clave por recurso lógico evita interbloqueos.
- `SET LOCAL lock_timeout` (p. ej. 15 s) y traducir el timeout a 503 "ocupado, reintenta"; nunca colgar al cliente.
- En FastAPI, las rutas que toman el bloqueo son `def` (threadpool), **no** `async def`: una espera bloqueante dentro de `async` para el event loop y tumba toda la app.
- Dentro del bloqueo, leer de la base (SQL), nunca de una caché en memoria.
- *Origen:* almacen T1.
- **Tiempos tras un bloqueo:** en Postgres `now()` es la hora de INICIO de la transacción. Si calculas plazos o "reintentar en" (`created_at + intervalo - now()`) después de esperar un lock, el resultado se pasa (86401 s en una ventana de 24 h). Usa `clock_timestamp()` o acota con `LEAST(...)`; en los tests de concurrencia no compares contra el máximo exacto. *Origen:* DinoDentis.
- **UPDATE de un grupo de filas** (mismo teléfono, misma familia) mientras otras transacciones o un barrido tocan esas filas: bloquéalas antes en orden fijo (`SELECT id ... ORDER BY id FOR UPDATE`) o reintenta una vez ante `40P01`; si no, deadlocks intermitentes → 500 o barrido perdido. *Origen:* DinoDentis.

## Retención y anonimización de datos personales
*Cuándo:* la política de privacidad promete borrar o anonimizar datos a los N días. *Origen:* DinoDentis.
- Un **barrido periódico** con la regla de vencimiento en una **función pura** (con tests de bordes) y conservando lo no personal (fecha, servicio, estado) para las estadísticas.
- Toda acción que **alarga** la retención (consentimiento, "conservar", reactivar) recalcula el límite con esa misma función dentro de su `SELECT ... FOR UPDATE` y rechaza (409) lo ya vencido; si no, se "rescatan" registros que el barrido aún no procesó y el resultado depende de cuándo pasó.
- Lo anonimizado no aparece en búsquedas ni exportaciones, y los avisos externos (calendario, correo) se reenvían sin los datos.

## Integraciones externas desde el backend
*Origen:* DinoDentis (Node/Express, válido para cualquier backend).
- **Avisos por WhatsApp con CallMeBot** (servicio de terceros no oficial, para alertas personales): responde a menudo **HTTP 200 con una página de error** (apikey inválida, número no activado): da por enviado solo si el cuerpo no contiene indicadores de error. La apikey va en la URL: **nunca registres la URL** ni `err.message`. El texto también queda en sus logs: no mandes datos personales, solo un id y un enlace al panel (que exige login). Canal oficial: WhatsApp Cloud API de Meta con plantilla aprobada.
- **Correo desde un hosting que bloquea SMTP** (p. ej. Railway en planes bajos): API HTTP (Resend) con dominio verificado; `EMAIL_FROM` en ese dominio. El correo como **respaldo** del canal principal (solo si este falla), para no saturar el buzón.
- **Invitaciones de Google Calendar por correo:** un correo aparte con solo el `.ics` `METHOD:REQUEST`, UID estable por registro y `SEQUENCE` que crece en cada cambio (guardado en BD); cancelar = `METHOD:CANCEL` con el mismo UID. El remitente debe ser distinto del calendario que recibe, y en Gmail "Añadir invitaciones" = "De todo el mundo" (o el remitente en contactos).
- **Reseñas de Google en la web:** Places API (New) desde el backend (clave fuera del navegador) con `X-Goog-FieldMask: reviews,rating,userRatingCount,googleMapsUri`. Devuelve como máximo 5 reseñas "más relevantes" (no las más nuevas): ordenar por `publishTime` y avisarlo. Google exige mostrar el autor (no se anonimiza). Caché en memoria + promesa compartida + cuota diaria en Cloud Console para que los bots no generen gasto; si falla, servir la última respuesta buena o testimonios fijos.
- **Place ID desde un enlace de Google Maps** (`...!1s0xAAAA:0xBBBB...`): es base64url sin `=` de los bytes `0a 12 09 <AAAA en 8 bytes LE> 11 <BBBB en 8 bytes LE>`. Se calcula sin API; compruébalo con el Place ID Finder.
