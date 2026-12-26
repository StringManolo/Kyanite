# Hoja de ruta

Ideas en las que se puede trabajar en el futuro. No es un calendario: las prioridades pueden cambiar.

## Experiencia de uso

- Seguir mejorando la configuración de Brush y el inicio de sesión.
- Mejorar los registros de init para diagnosticar problemas.
- Revisar el MOTD y la configuración de la shell.
- Valorar la inclusión de utilidades habituales que aún faltan.
- Explorar una papelera de reciclaje y copias en la nube.

## Compatibilidad de paquetes

- Probar más programas de uso común y detectar cuáles necesitan hooks.
- Seguir probando herramientas de desarrollo y de línea de comandos.
- Investigar problemas con aplicaciones que dan por hecho otro entorno Linux.
- Revisar cómo encajan otras shells con el inicio de sesión de Kyanite.

## Plataformas y estabilidad

- Seguir investigando el arranque y la terminal en QEMU.
- Probar el rootfs en otros entornos, como udocker.
- Publicar imágenes que funcionen directamente con `proot-distro`.
- Seguir probando las imágenes x86_64 y otros anfitriones.
- Explorar el trabajo con el kernel y otras formas de arrancar o desplegar.

## Seguridad y mantenimiento

- Revisar los archivos que incluye el rootfs.
- Seguir revisando la seguridad del gestor de paquetes y la elección de versiones.
- Revisar el equilibrio entre binarios estáticos con musl y componentes dinámicos.

## Tamaño y dependencias

- Revisar lo que ocupan y consumen Brush y uutils coreutils.
- Estudiar alternativas más pequeñas u optimizaciones concretas.

## Otras ideas

Son exploratorias y puede que no lleguen a Kyanite:

- Incluir [Kyanite Desktop](https://github.com/StringManolo/KyaniteDesktop) en el propio Kyanite (KyaniteAndroid ya lo trae)
- Nuevas posibilidades con kernels y dispositivos
- Una distribución aparte centrada en la seguridad, hecha con las herramientas de Kyanite

El README describe lo que Kyanite ofrece hoy. Esta página recoge posibilidades, no promesas.
