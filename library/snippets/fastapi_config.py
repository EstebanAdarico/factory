"""Configuración 12-factor: todo sale de variables de entorno (local, Docker, Railway, Render, VPS).

Origen: proyecto almacen. Documenta cada variable en `backend/.env.example`; `.env` nunca va a git.
"""
from __future__ import annotations

import os
from dataclasses import dataclass, field


def normalize_db_url(url: str) -> str:
    """Railway, Render y Heroku entregan `postgres://` o `postgresql://`; SQLAlchemy necesita el driver psycopg 3."""
    for prefix in ("postgres://", "postgresql://"):
        if url.startswith(prefix):
            return "postgresql+psycopg://" + url[len(prefix):]
    return url


def _list(value: str | None) -> list[str]:
    return [v.strip() for v in (value or "").split(",") if v.strip()]


def _env(name: str, default: str | None = None) -> str | None:
    return os.environ.get(name) or default  # "" cuenta como no definido


@dataclass(frozen=True)
class Settings:
    database_url: str = field(default_factory=lambda: normalize_db_url(
        _env("DATABASE_URL", "postgresql+psycopg://app:app_dev_only@localhost:5432/app")))
    cors_origins: list[str] = field(default_factory=lambda: _list(_env("CORS_ORIGINS")))
    app_user: str | None = field(default_factory=lambda: _env("APP_USER"))
    app_password: str | None = field(default_factory=lambda: _env("APP_PASSWORD"))
    max_upload_mb: int = field(default_factory=lambda: int(_env("MAX_UPLOAD_MB", "40")))
    static_dir: str | None = field(default_factory=lambda: _env("STATIC_DIR"))  # web compilada (prod)
    log_level: str = field(default_factory=lambda: _env("LOG_LEVEL", "INFO"))


settings = Settings()
