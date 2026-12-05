# SEO (webs públicas)

> Probado en producción: DinoDentis (React + Vite + Express, Google lo indexó con canónica correcta).
> Las apps internas detrás de login no lo necesitan: ahí, `<meta name="robots" content="noindex">`.

## Base de cada página
- `<title>` único (≤ 60 caracteres) y `<meta name="description">` (≤ 155).
- `<html lang="es">`, un solo `<h1>`, jerarquía de encabezados sin saltos.
- URL canónica (`<link rel="canonical">`), Open Graph (`og:title`, `og:description`, `og:image`) y Twitter card.
- Imágenes con `alt`, `width`/`height` y formatos modernos (WebP/AVIF), `loading="lazy"` fuera del primer pantallazo.

## SPA con React
- Una SPA pura entrega HTML vacío: para páginas que deban posicionar, **pre-render/SSG** (o un framework con SSR) en vez de solo `index.html`.
- `title`/`meta` por ruta (no el mismo en todas).
- **Pre-render sin framework ni navegador en el build** (React Router + Vite + Express): `vite build --ssr src/entry-server.jsx` (renderToString + StaticRouter) y un script Node que inyecta el HTML en `<div id="root">` y cambia title/description/canonical/OG por página; `app.html` vacío y `noindex` para el panel; `404.html`. En el cliente basta `createRoot` (sustituye el contenido, sin errores de hidratación). El servidor elige el archivo por ruta y da **404 real** en lo desconocido. El SSR se compila **dentro** del proyecto (fuera no resuelve `react`). Títulos y descripciones en un módulo con tests de longitud. *Origen:* DinoDentis.

## Sitio
- `robots.txt` y `sitemap.xml` generados en el build.
- HTTPS, redirección única www/no-www, 404 reales (no 200 con "no encontrado").
- Core Web Vitals: LCP < 2,5 s, CLS < 0,1, INP < 200 ms. Medir con Lighthouse antes de publicar.
- Datos estructurados (JSON-LD) según el tipo de negocio (`LocalBusiness`, `Product`, `Article`).

## Después de publicar (negocio local)
- Search Console: propiedad de **dominio** verificada por TXT (no borrar ese TXT), enviar `sitemap.xml`, pedir indexación de la portada.
- Perfil de Empresa de Google: categoría principal exacta, servicios, horario, fotos, enlace a la web y reseñas (responderlas). Mismo nombre, dirección y teléfono en web, perfil y redes.
- PageSpeed Insights en móvil tras cada cambio grande. *Origen:* DinoDentis.
