# Calidad: definición de "terminado"

El spec-writer copia a la sección de validación de cada spec los puntos que apliquen a la tarea. Una feature no está terminada si falla uno que aplique.

## Siempre
- [ ] Tests que fallaban antes del cambio y pasan después (TDD). Las reglas de negocio son funciones puras con tests unitarios.
- [ ] Toda la suite pasa (backend y frontend), no solo los tests nuevos.
- [ ] Sin secretos, datos de clientes ni rutas de un equipo en el código (ver `security.md`).
- [ ] Las decisiones no obvias quedan en `brain/decisions.md` con su porqué.

## API
- [ ] Validación en el servidor, aunque la UI ya valide.
- [ ] Errores con código correcto (422/409/404) y mensaje que entiende el usuario final, no un 500.
- [ ] Límites de largo y tamaño en todo lo que entra (campos, archivos).
- [ ] Cambios de esquema con migración, probados contra Postgres real.

## Interfaz
- [ ] Estados de carga, vacío y error en cada pantalla que pide datos.
- [ ] Usable con teclado; etiquetas en los campos; contraste legible.
- [ ] Responsive hasta 360 px de ancho, salvo que el brain diga que es solo escritorio.
- [ ] Textos en el idioma y vocabulario del usuario (el del brain).
- [ ] Acciones destructivas o irreversibles piden confirmación.

## Producción
- [ ] Config solo por entorno, documentada en `.env.example`.
- [ ] Health check que comprueba la BD.
- [ ] Nada sensible en logs.
- [ ] Checklist de `deploy.md` revisado antes del primer despliegue.
- [ ] Si es web pública: checklist de `seo.md`.
