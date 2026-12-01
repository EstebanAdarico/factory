# Seguridad

## Datos sensibles sin login propio → basic auth por entorno
*Cuándo:* la app maneja datos de personas/empresas (nombres, RUC, DNI) y todavía no tiene usuarios.
- Middleware que protege **toda** la app (web y API) si `APP_USER` y `APP_PASSWORD` están definidos → `snippets/fastapi_basic_auth.py`.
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
