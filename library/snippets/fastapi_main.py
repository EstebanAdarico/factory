"""App FastAPI que sirve API (/api) y la web React compilada en el mismo dominio: sin CORS en producción.

Origen: proyecto almacen. Combina con fastapi_config.py, fastapi_basic_auth.py y Dockerfile.fullstack.
"""
import logging
from pathlib import Path

from fastapi import APIRouter, Depends, FastAPI, HTTPException
from fastapi.middleware.cors import CORSMiddleware
from fastapi.middleware.gzip import GZipMiddleware
from fastapi.responses import FileResponse
from fastapi.staticfiles import StaticFiles
from sqlalchemy import text
from sqlalchemy.orm import Session

from app.auth import BasicAuthMiddleware
from app.config import settings
from app.db import get_db

logging.basicConfig(level=settings.log_level)

router = APIRouter(prefix="/api")  # TODAS las rutas bajo /api


@router.get("/health")
def health(db: Session = Depends(get_db)):
    """Health check del proveedor: 200 solo si la BD responde. Sin autenticación."""
    db.execute(text("SELECT 1"))
    return {"ok": True}


app = FastAPI(title="Mi App — API")
app.add_middleware(GZipMiddleware, minimum_size=1000)
if settings.app_user and settings.app_password:
    app.add_middleware(BasicAuthMiddleware, user=settings.app_user, password=settings.app_password)
if settings.cors_origins:  # solo en desarrollo o si la web vive en otro dominio
    app.add_middleware(CORSMiddleware, allow_origins=settings.cors_origins, allow_credentials=True,
                       allow_methods=["*"], allow_headers=["*"])
app.include_router(router)

if settings.static_dir and Path(settings.static_dir, "index.html").is_file():
    static = Path(settings.static_dir).resolve()
    app.mount("/assets", StaticFiles(directory=static / "assets"), name="assets")

    @app.get("/{path:path}", include_in_schema=False)
    def spa(path: str):
        if path.startswith("api/"):
            raise HTTPException(404, "Ruta de API inexistente")  # no devolver index.html a la API
        file = (static / path).resolve()
        if path and file.is_file() and file.is_relative_to(static):  # bloquea ../ (path traversal)
            return FileResponse(file)
        return FileResponse(static / "index.html")  # rutas del router de React
