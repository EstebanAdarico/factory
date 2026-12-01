# SEO (webs públicas)

> Aún sin proyecto público que lo haya probado: es la base. Al cosechar el primero, marcar lo comprobado con *Origen*.
> Las apps internas detrás de login no lo necesitan: ahí, `<meta name="robots" content="noindex">`.

## Base de cada página
- `<title>` único (≤ 60 caracteres) y `<meta name="description">` (≤ 155).
- `<html lang="es">`, un solo `<h1>`, jerarquía de encabezados sin saltos.
- URL canónica (`<link rel="canonical">`), Open Graph (`og:title`, `og:description`, `og:image`) y Twitter card.
- Imágenes con `alt`, `width`/`height` y formatos modernos (WebP/AVIF), `loading="lazy"` fuera del primer pantallazo.

## SPA con React
- Una SPA pura entrega HTML vacío: para páginas que deban posicionar, **pre-render/SSG** (o un framework con SSR) en vez de solo `index.html`.
- `title`/`meta` por ruta (no el mismo en todas).

## Sitio
- `robots.txt` y `sitemap.xml` generados en el build.
- HTTPS, redirección única www/no-www, 404 reales (no 200 con "no encontrado").
- Core Web Vitals: LCP < 2,5 s, CLS < 0,1, INP < 200 ms. Medir con Lighthouse antes de publicar.
- Datos estructurados (JSON-LD) según el tipo de negocio (`LocalBusiness`, `Product`, `Article`).
