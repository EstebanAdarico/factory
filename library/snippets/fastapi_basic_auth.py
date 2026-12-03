"""Basic auth para toda la app (web + API) salvo el health check. Falla cerrado.

Origen: proyecto almacen. Úsalo cuando la app maneja datos sensibles y aún no tiene login propio.
Requisitos: HTTPS delante (Railway/Render/Caddy lo dan).

Falla cerrado: sin APP_USER/APP_PASSWORD la app no arranca, salvo con un modo dev explícito
(nunca "si no hay clave, queda abierta"):

    if settings.app_user and settings.app_password:
        app.add_middleware(BasicAuthMiddleware, user=settings.app_user, password=settings.app_password,
                           realm="Mi App")
    elif not settings.auth_disabled_dev:  # AUTH_DISABLED_DEV=1 solo en local
        raise RuntimeError("Faltan APP_USER/APP_PASSWORD: la app no arranca abierta")
"""
from __future__ import annotations

import base64
import binascii
import secrets

from starlette.middleware.base import BaseHTTPMiddleware
from starlette.requests import Request
from starlette.responses import JSONResponse, Response

OPEN_PATHS = {"/api/health"}  # el health check del proveedor no manda credenciales


class BasicAuthMiddleware(BaseHTTPMiddleware):
    def __init__(self, app, user: str, password: str, realm: str = "App"):
        super().__init__(app)
        self.user, self.password, self.realm = user.encode(), password.encode(), realm

    async def dispatch(self, request: Request, call_next) -> Response:
        if request.method == "OPTIONS" or request.url.path in OPEN_PATHS:
            return await call_next(request)
        header = request.headers.get("authorization", "")
        if header.lower().startswith("basic "):
            try:
                user, _, pwd = base64.b64decode(header[6:]).partition(b":")
            except (binascii.Error, ValueError):
                user, pwd = b"", b""
            # `&` y no `and`: compara siempre ambos campos (tiempo constante, no filtra cuál falló)
            if secrets.compare_digest(user, self.user) & secrets.compare_digest(pwd, self.password):
                return await call_next(request)
        return JSONResponse({"detail": "Autenticación requerida"}, status_code=401,
                            headers={"WWW-Authenticate": f'Basic realm="{self.realm}"'})
