"""Lectura tolerante de tablas Excel cuyo formato exacto no controlas (las manda el cliente o un proveedor).

Origen: proyecto almacen (llegadas de mercadería y listas de precios). Requiere pandas + python-calamine.
Busca la fila de encabezado por sinónimos en las primeras filas de cada hoja; no toca la BD.

Uso:
    SYN = {"code": ["CODIGO", "COD", "SKU"], "qty": ["CANTIDAD", "CANT"], "price": ["PRECIO", "P UNIT"]}
    match, rows = read_table(archivo, SYN, required=["code", "qty"])
    for n_fila, r in rows:
        qty = parse_number(r["qty"])  # None → error legible: f"Fila {n_fila}: cantidad inválida"
"""
from __future__ import annotations

import math
import re
import unicodedata
from collections.abc import Mapping, Sequence
from dataclasses import dataclass
from typing import IO, Any

import pandas as pd

_PUNCT = re.compile(r"[°º.:_/\-]")
_SPACES = re.compile(r"\s+")


def normalize_header(s: Any) -> str:
    """Mayúsculas, sin acentos, sin °º.:_/- y sin espacios repetidos ("N° Guía" → "N GUIA")."""
    if s is None or isinstance(s, float) and math.isnan(s):
        return ""
    text = unicodedata.normalize("NFD", str(s).upper())
    text = "".join(c for c in text if unicodedata.category(c) != "Mn")
    return _SPACES.sub(" ", _PUNCT.sub(" ", text)).strip()


@dataclass(frozen=True)
class HeaderMatch:
    sheet: str
    row: int  # índice 0 de la fila de encabezado en la hoja (fila Excel = row + 1)
    columns: dict[str, int]  # campo → índice de columna
    headers: tuple[str, ...] = ()  # textos normalizados de la fila de encabezado ("PRECIO $" → moneda, etc.)


def _match_row(cells: Sequence[Any], synonyms: Mapping[str, Sequence[str]]) -> dict[str, int]:
    headers = [normalize_header(c) for c in cells]
    used: set[int] = set()
    out: dict[str, int] = {}
    for field, names in synonyms.items():
        for name in (normalize_header(n) for n in names):
            col = next((i for i, h in enumerate(headers) if h == name and i not in used), None)
            if col is not None:
                out[field] = col
                used.add(col)
                break
    return out


def find_header(raw: Mapping[str, pd.DataFrame] | pd.DataFrame, synonyms: Mapping[str, Sequence[str]],
                required: Sequence[str], max_scan: int = 20) -> HeaderMatch:
    """Primera fila (de la primera hoja que la tenga) donde aparecen todos los campos requeridos."""
    sheets = {"": raw} if isinstance(raw, pd.DataFrame) else raw
    for sheet, df in sheets.items():
        for i in range(min(max_scan, len(df))):
            cells = list(df.iloc[i])
            cols = _match_row(cells, synonyms)
            if all(f in cols for f in required):
                return HeaderMatch(sheet, i, cols, tuple(normalize_header(c) for c in cells))
    expected = "; ".join(f"{f}: {', '.join(synonyms[f])}" for f in required)
    raise ValueError(f"No se encontró la fila de encabezados. Columnas esperadas: {expected}")


def read_raw(src: str | IO[bytes]) -> dict[str, pd.DataFrame]:
    """Todas las hojas sin encabezado (calamine lee .xlsx, .xlsm y .xls)."""
    if hasattr(src, "seek"):
        src.seek(0)
    return pd.read_excel(src, sheet_name=None, header=None, engine="calamine")


def read_table(src: str | IO[bytes], synonyms: Mapping[str, Sequence[str]], required: Sequence[str],
               max_scan: int = 20) -> tuple[HeaderMatch, list[tuple[int, dict[str, Any]]]]:
    """Encabezado detectado + filas debajo como (n° de fila Excel, {campo: valor}); omite filas vacías."""
    raw = read_raw(src)
    match = find_header(raw, synonyms, required, max_scan)
    df = raw[match.sheet]
    rows = []
    for i in range(match.row + 1, len(df)):
        values = {f: _value(df.iat[i, c]) for f, c in match.columns.items()}
        if any(v is not None for v in values.values()):
            rows.append((i + 1, values))
    return match, rows


def _value(v: Any) -> Any:
    if v is None or isinstance(v, float) and math.isnan(v):
        return None
    if isinstance(v, str) and not v.strip():
        return None
    return v


def parse_number(v: Any) -> float | None:
    """Número tolerante: 12.5, "12,5", "1.234,50", "$ 12.50", "US$ 12.50", "S/ 12.50". None si no se entiende."""
    if v is None or isinstance(v, bool):
        return None
    if isinstance(v, (int, float)):
        return None if isinstance(v, float) and math.isnan(v) else float(v)
    s = re.sub(r"[^\d.,\-]", "", str(v))
    s = s.lstrip(".,")
    if not re.search(r"\d", s):
        return None
    if "," in s and "." in s:
        dec = "," if s.rfind(",") > s.rfind(".") else "."
        s = s.replace("." if dec == "," else ",", "").replace(",", ".")
    elif "," in s:
        s = s.replace(",", ".") if s.count(",") == 1 else s.replace(",", "")
    elif s.count(".") > 1:
        s = s.replace(".", "")
    try:
        return float(s)
    except ValueError:
        return None


def normalize_unit(v: Any, aliases: Mapping[str, str] | None = None) -> str | None:
    """Unidad normalizada; `aliases` mapea variantes a la forma canónica, p. ej. {"METROS": "MT", "UND": "PZ"}."""
    text = normalize_header(v)
    if not text:
        return None
    return (aliases or {}).get(text, text)
