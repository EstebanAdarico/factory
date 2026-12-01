# Importar Excel de terceros

*Cuándo:* el cliente o un proveedor manda Excel cuyo formato no controlas o aún no conoces. *Origen:* almacen.

- Leer con **pandas + python-calamine** (`engine="calamine"`): rápido y lee `.xlsx/.xlsm/.xls`.
- **Detectar la fila de encabezado por sinónimos** en las primeras ~20 filas de cada hoja, con encabezados normalizados (mayúsculas, sin acentos ni `°.:_/-`) → `snippets/excel_sheet.py`.
- Números tolerantes: `12,5`, `1.234,50`, `US$ 12.50`, `S/ 12.50` → `parse_number`.
- Errores **por fila** con el número de fila de Excel, juntos, sin abortar al primero.
- Flujo en dos pasos: `POST …/preview` (no escribe) → `POST …` confirma, y el servidor **vuelve a validar todo**.
- Importación idempotente: reimportar el mismo archivo deja la BD igual. Reemplazos completos (ej. lista de precios) en **una transacción**; si no hay filas válidas, 422 sin borrar lo anterior.
- Por consola también: `python -m app.importer ruta.xlsx`.
- Antes de programar, analizar el Excel real (hojas, fórmulas, reglas ocultas) y documentar el dominio en `brain/`.
