# Frontend (React + Vite + TypeScript + Tailwind)

## Stack probado
React 19, Vite, TypeScript, Tailwind 4, vitest + Testing Library. *Origen:* almacen.

## Estructura
- `src/lib/types.ts` = **contrato de datos con el backend**. El backend lo respeta; si cambia, cambian los dos.
- `src/lib/rules.ts` = reglas de negocio y filtros como **funciones puras testeadas** (`rules.test.ts`). Las páginas solo pintan.
- `src/lib/data.tsx` = carga inicial (`GET /api/bootstrap`) en un contexto.
- Helper `api()`: no forzar `Content-Type: application/json` cuando el cuerpo es `FormData`.

## Desarrollo contra cualquier backend
Proxy de `/api` configurable con `API_TARGET` + `API_AUTH` en `frontend/.env.local` → `snippets/vite.config.ts`. Permite editar la web en local contra producción.

## Filtros compartibles en la URL
- `useSearchParams` con `replace` (no llena el historial).
- No escribir los valores por defecto; ignorar los inválidos.
- El filtrado es una función pura en `rules.ts`.

## Fechas
- Decidir explícitamente contra qué fecha se mide ("hoy del navegador" vs. fecha de corte de los datos) y dejarlo escrito en `brain/decisions.md`: es fuente típica de bugs ("nunca vence").

## Impresión
- Reportes imprimibles con CSS de impresión A4 desde el navegador; sin generar PDF en el backend.
- Firmas al pie (línea, nombre, fecha) cuando el documento se firma en papel.

## Accesibilidad
- Combobox con roles ARIA (`combobox`, `listbox`, `option`, `aria-activedescendant`) y teclado.
- Un color reservado para un significado (ej. naranja = lo que sale) y usado solo para eso.

## Fotos recortadas con transparencia
- `filter: drop-shadow(...)` + `mask-image` sobre un PNG/WebP con alfa: Chromium pinta un recuadro claro del tamaño de la imagen. Quita el `filter` y conserva la máscara; la sombra, en un elemento aparte. Revísalo con captura real, no solo con tests. *Origen:* DinoDentis.
