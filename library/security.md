# Seguridad

## Datos sensibles sin login propio → basic auth por entorno
*Cuándo:* la app maneja datos de personas/empresas (nombres, RUC, DNI) y todavía no tiene usuarios.
- Middleware que protege **toda** la app (web y API) con `APP_USER` y `APP_PASSWORD` → `snippets/fastapi_basic_auth.py`.
- **Falla cerrado:** en producción, si falta alguna de las dos variables la app no arranca (o responde 503); nunca queda abierta "porque no se configuró". Abierto solo con un modo dev explícito.
- Solo `GET /api/health` queda abierto (lo llama el proveedor sin credenciales).
- Comparación con `secrets.compare_digest` sobre usuario **y** clave (con `&`, no `and`).
- Siempre detrás de HTTPS. **Nunca desplegar sin las dos variables**: ponlo en el checklist de deploy.
- *Origen:* almacen.

## Datos del negocio fuera de git
- `data/`, `*.xlsx`, `*.xlsm`, volcados JSON y `.env` en `.gitignore` **desde el primer commit**.
- Los tests usan fixtures construidas en código, nunca el Excel real. El test con datos reales se marca (`@pytest.mark.real_data`) y se salta si el archivo no existe.
- Exportaciones para el frontend: sin nombres ni identificadores personales salvo que la pantalla los necesite.

## Subidas de archivos
- Lista blanca de extensiones (`.xlsx/.xlsm/.xls`) y límite `MAX_UPLOAD_MB` por entorno.
- Nunca confiar en la vista previa del cliente: **el servidor reclasifica/valida al confirmar**.
- Límites de largo en cada campo que va a una columna `VARCHAR(n)` → error 422 por fila, no un 500 de la BD.

## Servir archivos estáticos
- Resolver la ruta y comprobar `is_relative_to(static_dir)` antes de `FileResponse` (bloquea `../`). Ver `snippets/fastapi_main.py`.
- Las rutas `api/*` inexistentes devuelven 404, no el `index.html` de la SPA.

## Contenedores
- Imagen de producción con usuario sin privilegios (`useradd --uid 10001`, `USER app`).
- Puertos de desarrollo atados a `127.0.0.1` en compose.
- Contraseñas de compose marcadas `*_dev_only` y nunca reutilizadas en producción.

## Config
- Nada hardcodeado: ni credenciales, ni `localhost`, ni rutas de un equipo. Todo por entorno → `snippets/fastapi_config.py`.
- `.env.example` documenta cada variable; `.env` / `.env.local` nunca van a git.

## Entrada hostil que rompe la app para siempre
*Cuándo:* cualquier endpoint que guarde lo que recibe. El peor caso no es un 422 mal dado, sino **una sola petición válida para el servidor que deja otra pantalla en 500 permanente** (lo guardado revienta al leerse después).
- Todo `float` con `allow_inf_nan=False` y un tope (`le=`): `Infinity`/`NaN`/`1e308` pasan `gt=0` y luego rompen el JSON o los cálculos al leer.
- Todo `int` que va a una columna `Integer` con rango; todo `str` con `max_length` = largo de la columna (también tras normalizar, p. ej. `upper()`); rechazar `\x00` (Postgres no lo guarda).
- Fechas acotadas a un rango plausible (p. ej. 2000-01-01..hoy en la zona del negocio): `9999-12-31` hace desbordar `fecha + timedelta` en cualquier informe.
- Correlativos que el cliente propone: aceptar solo `siguiente..siguiente + N`; un número enorme agota la serie para siempre.
- Al revisar: por cada campo nuevo, prueba `Infinity`, `NaN`, `1e308`, `-1`, `""`, `\x00`, un texto de 10 000 caracteres y una fecha `9999-12-31`, y luego **llama a los GET que leen ese dato**.
- *Origen:* almacen (auditorías de T1/T1b).

## Scripts que manejan credenciales de BD y volcados
- Credenciales de libpq solo por variables `PG*` en el `env=` del proceso hijo, partiendo de un entorno sin `PG*` heredadas; **nunca** la URL en argv (se ve en `ps`). Rechaza `\x00` en la URL.
- `sslmode=require` por defecto en hosts no locales, salvo que la URL diga otra cosa.
- Archivos con datos personales: `os.open(O_CREAT|O_EXCL|O_NOFOLLOW, 0o600)` + `fchmod`; si la carpeta ya existía, `lstat` y rechazar symlink, ajena o escribible por otros. Publicar con `os.link` (no `os.replace`, que pisa un destino aparecido en una carrera) y traducir el `OSError` de sistemas sin enlaces duros.
- Rutas de archivo después de `--` en la llamada a la herramienta (un archivo `--file=x` no debe leerse como opción).
- *Origen:* almacen T5.

## Imágenes protegidas / anti-hotlinking (Express + helmet)
*Cuándo:* fotos que el cliente no quiere que se reutilicen fuera de su web. *Origen:* DinoDentis.
- helmet ya envía `Cross-Origin-Resource-Policy: same-origin` en todo: no lo pises con `same-site` (lo aflojas).
- Para navegadores que ignoran CORP, rechaza `Sec-Fetch-Site: cross-site`. Con `Referrer-Policy: no-referrer` (default de helmet) el Referer casi nunca llega: la señal útil es `Sec-Fetch-Site`.
- Marca de agua estampada al subir (no en CSS), capa transparente encima de la imagen y ocultarlas al imprimir: dificulta, no impide. Dilo así al cliente.
