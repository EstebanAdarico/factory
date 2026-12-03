# Importar Excel de terceros

*Cuándo:* el cliente o un proveedor manda Excel cuyo formato no controlas o aún no conoces. *Origen:* almacen.

- Leer con **pandas + python-calamine** (`engine="calamine"`): rápido y lee `.xlsx/.xlsm/.xls`.
- **Detectar la fila de encabezado por sinónimos** en las primeras ~20 filas de cada hoja, con encabezados normalizados (mayúsculas, sin acentos ni `°.:_/-`) → `snippets/excel_sheet.py`.
- **Encabezados repetidos** (dos `CANTIDAD`, dos `GR1` para entrega 1 y 2): `_match_row` no reutiliza columnas, así que el primer campo que pide un nombre se lleva la primera aparición y el siguiente, la segunda. Ordena los campos del diccionario de sinónimos en el orden de las columnas.
- **El encabezado también trae datos:** `PRECIO $` / `PRECIO S/` indica la moneda. Guárdalo (`HeaderMatch.headers`) y úsalo como valor por defecto. Si la fila trae su propio valor (columna `MONEDA`), ese manda.
- **Centinelas de macros:** un `0` o `-` que la macro escribe en vez de dejar la celda vacía cuenta como vacío, no como un código o valor real.
- **Detectar el tipo de archivo** probando los parsers: si uno lo reconoce, ese es; si lo reconocen varios o ninguno, `ValueError` y se le pide al usuario que elija. Rebobina el archivo (`seek(0)`) antes de cada intento.
- **Reparar con evidencia, nunca en silencio:** un valor imposible (fecha de 1900 por error de tipeo) se corrige solo si otra fila del mismo archivo lo confirma (p. ej. la misma guía con fecha válida) y siempre con un aviso que diga qué fila se cambió. Si no hay evidencia, error por fila y no se carga.
- Números tolerantes: `12,5`, `1.234,50`, `US$ 12.50`, `S/ 12.50` → `parse_number`.
- Errores **por fila** con el número de fila de Excel, juntos, sin abortar al primero.
- Flujo en dos pasos: `POST …/preview` (no escribe) → `POST …` confirma, y el servidor **vuelve a validar todo**.
- Importación idempotente: reimportar el mismo archivo deja la BD igual. Reemplazos completos (ej. lista de precios) en **una transacción**; si no hay filas válidas, 422 sin borrar lo anterior.
- Por consola también: `python -m app.importer ruta.xlsx`.
- Antes de programar, analizar el Excel real (hojas, fórmulas, reglas ocultas) y documentar el dominio en `brain/`.
