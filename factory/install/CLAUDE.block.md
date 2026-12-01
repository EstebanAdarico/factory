<!-- factory:start — bloque gestionado por setup.sh (--update lo reemplaza); escribe lo tuyo fuera de él -->
## Software Factory

Este proyecto usa la Software Factory (`/factory "tarea"`). La memoria del proyecto está en `brain/`; los patrones probados en otros proyectos, en `library/`.

**Antes de diseñar o implementar** algo de seguridad, backend, frontend, importación de datos, despliegue o SEO, lee el archivo de `library/` del área y aplica sus patrones y `snippets/` en vez de reinventarlos. Si chocan con `brain/`, manda el brain. Usa `library/quality.md` como definición de "terminado".

**Cuando aprendas algo que serviría en otros proyectos** (un bug no obvio, un patrón que funcionó, un error de un proveedor, algo que costó varias vueltas), añádelo al final de `factory/lessons.md` con su formato, en el momento, sin esperar a que te lo pidan. Solo lo genérico: nada de datos ni reglas de negocio del cliente. `library/` no se edita aquí (la sobrescribe `setup.sh --update`); las lecciones se repasan y pasan a la library de la fábrica.
<!-- factory:end -->
