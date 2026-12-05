# Herramientas y entorno de trabajo

Trampas del día a día del builder (worktrees, tests, capturas, shell). *Origen:* DinoDentis.

## Worktrees de la fábrica
- Con `node_modules` enlazado al del repo principal, `npm uninstall/install <pkg>` modificaría el compartido y rompería el principal: usa `--package-lock-only` (solo `package.json` y el lock); la instalación real se hace al mergear.

## Tests
- `node --test` con `mock.method(process.stdout, "write", ...)`: el reporter del hijo escribe por stdout, así que el archivo entero sale como un único `✖ test failed` sin detalle. Inyecta una función de salida en el código en vez de simular stdout.
- Si una suite falla entera al instante, mira primero si falta la base de pruebas (`TEST_DATABASE_URL`) antes de buscar un bug.

## Capturas de pantalla para revisar la UI
- `brave-browser --headless --screenshot` termina sin error pero no escribe el archivo (el wrapper ignora el flag). Lanza el binario real (`/opt/brave.com/brave/brave --headless=new --remote-debugging-port=...`) y pide la captura por CDP (`Emulation.setDeviceMetricsOverride` para móvil + `Page.captureScreenshot`) con el WebSocket nativo de Node 22, sin Puppeteer.

## Shell
- `pkill -f <patrón>` dentro del mismo comando de shell se mata a sí mismo: usa `fuser -k <puerto>/tcp`.
- En **zsh**, `set -- $var` NO separa por espacios (no hay word splitting): un bucle así manda argumentos vacíos y parece que "no hay datos". Usa `${=var}` o escribe los argumentos literales. Antes de concluir "no existe", prueba el comando con un caso que sabes que existe.
- Los globs sin coincidencias fallan en zsh (`no matches found`): `grep --include=*.js` va entre comillas.
