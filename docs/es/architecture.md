# Arquitectura

Kyanite es un sistema Linux ligero con sus componentes principales escritos en Rust y acceso a los paquetes de Debian.

## Visión general

Los componentes en Rust que vienen preinstalados están enlazados estáticamente con musl:

- El init de Kyanite
- `kpkg`
- Brush
- uutils coreutils
- uutils-extra
- KyaniteAuth

El rootfs incluye además glibc para los paquetes de Debian, que usan enlace dinámico.

## Secuencia de arranque

1. Un lanzador entra en el rootfs, normalmente con PRoot.
2. El lanzador ejecuta `/bin/sh`.
3. `/bin/sh` apunta a `/sbin/init`.
4. El init de Kyanite prepara la terminal y, si existen KyaniteAuth y `/etc/shadow`, empieza por `login`; después, el usuario obtiene Brush como shell de inicio de sesión. Si no, abre Brush directamente. En el primer arranque interactivo sin usuarios normales, un asistente puede crear uno.
5. Init recoge los procesos huérfanos y termina cuando se cierra la shell.

Cuando un programa llama a `/bin/sh` (`sh -c`, un script o una tubería) e init no es el PID 1, no abre una sesión: se sustituye por Brush y le pasa los argumentos.

Dentro del entorno de Kyanite, init se ejecuta como PID 1.

## Formas de arrancar

**Con un lanzador (PRoot o contenedor).** Es la secuencia anterior. El kernel lo pone el anfitrión.

**Desde una imagen x86_64 (máquina virtual o PC real).**

1. El firmware (BIOS o UEFI) arranca GRUB desde la partición `KYBOOT`.
2. GRUB carga el kernel y el initramfs de Alpine, y monta como raíz la partición ext4 `kyroot`.
3. El kernel ejecuta `boot-init` como PID 1. Este lanza `hw-setup` una vez (controladores, red por cable con DHCP y teclado de la consola) y se sustituye por `kyanite-init`.
4. A partir de aquí, la secuencia es la misma.

El live ISO usa otro initramfs, que localiza el medio, carga el rootfs desde un squashfs y mantiene los cambios en RAM. Incluye además un instalador (una pequeña capa de Alpine) que puede borrar un disco, instalar junto a Windows o instalar en las particiones que elijas.

## Componentes principales

| Componente | De qué se encarga |
| --- | --- |
| `kyanite-init` | PID 1, arranque de la shell, terminal, control de trabajos y procesos huérfanos |
| [KyaniteAuth](https://github.com/StringManolo/KyaniteAuth) | Usuarios y cuentas: `login`, `su`, `sudo`, `visudo` y `passwd`. Los usuarios nuevos reciben la configuración de la shell desde `/etc/skel` |
| Brush | Shell interactiva |
| uutils coreutils | Comandos habituales |
| [uutils-extra](https://github.com/StringManolo/uutils-extra) | Utilidades que no están en coreutils, como `find`, `grep`, `sed`, `ps`, `tar` y `file`, en un solo binario |
| `kpkg` | Índices de paquetes, dependencias, instalación y actualizaciones de la base |
| glibc | Soporte para los paquetes de Debian |
| `kvi` | Editor ligero al estilo de vi, de [uutils-extra](https://github.com/StringManolo/uutils-extra). `vi`, `vim`, `ex` y `view` lo abren mediante `kvi-wrapper`; si instalas el `vim` de Debian, pasan a abrir Vim |

## musl y glibc

Las herramientas en Rust usan musl enlazado estáticamente, así que no dependen de glibc.

El rootfs incluye también glibc para ejecutar los paquetes de Debian. Así se combina una base compacta con el catálogo de Debian.

## Instalación de paquetes

`kpkg` descarga los paquetes de Debian, verifica los metadatos del repositorio y las sumas de los paquetes, resuelve las dependencias y los extrae en el sistema.

La configuración de cada paquete se hace con hooks declarativos. Consulta [hooks de paquetes](package-hooks.md).

## Actualizaciones de la base

La base de Kyanite se actualiza aparte de los paquetes de Debian. Las releases de GitHub contienen los archivos y el manifiesto necesarios para actualizarla sin perder los archivos que hayas modificado.

Consulta [versiones](releases.md) y [actualización de la base con kpkg](kpkg.md#actualizar-la-base-de-kyanite).

## Modelo de ejecución

Kyanite se distribuye como rootfs, que usa el kernel del anfitrión, y como imágenes x86_64 con kernel propio. Sobre plataformas y aislamiento, consulta las [limitaciones conocidas](limitations.md) y [SECURITY.es.md](../../SECURITY.es.md).
