# Arquitectura

Kyanite es un sistema de archivos raíz de Linux mínimo, construido en torno a un pequeño conjunto de componentes básicos escritos en Rust y un entorno de paquetes compatible con Debian.

## Visión general del sistema

Los componentes de Rust preinstalados están enlazados estáticamente con musl:

- Kyanite init
- `kpkg`
- Brush
- uutils coreutils

El sistema de archivos raíz también incluye un runtime glibc para los paquetes de Debian enlazados dinámicamente.

## Secuencia de arranque

El flujo básico de arranque es:

1. Un lanzador entra en el sistema de archivos raíz, normalmente con PRoot.
2. El lanzador invoca `/bin/sh`.
3. `/bin/sh` apunta a `/sbin/init`.
4. Kyanite init configura la terminal e inicia Brush como shell de inicio de sesión.
5. Init recoge los procesos huérfanos y termina cuando termina la shell.

Init se ejecuta como PID 1 dentro del entorno de Kyanite.

## Rutas de arranque

Kyanite arranca de una de estas dos formas:

**Bajo un lanzador (PRoot, contenedor).** Es la secuencia anterior. El anfitrión aporta el kernel.

**Desde una imagen x86_64 arrancable (máquina virtual o PC real).**

1. El firmware (BIOS o UEFI) inicia GRUB desde la partición `KYBOOT`.
2. GRUB carga el kernel y el initramfs de Alpine, y monta la partición ext4 `kyroot` como sistema de archivos raíz.
3. El kernel inicia `boot-init` como PID 1. Este ejecuta `hw-setup` una vez (detección de controladores, red por cable con DHCP y distribución de teclado de la consola) y después se reemplaza por `kyanite-init`.
4. A partir de aquí el flujo es el mismo que el anterior: init inicia Brush.

La ISO live arranca un initramfs distinto que localiza el medio, carga el sistema de archivos raíz desde un squashfs y guarda los cambios en RAM. También incluye un instalador (una pequeña capa de Alpine) que puede borrar un disco, instalar junto a Windows o instalar en las particiones que elijas.

## Componentes principales

| Componente | Responsabilidad |
| --- | --- |
| `kyanite-init` | PID 1, arranque de la shell, control de la terminal y de trabajos, recogida de procesos huérfanos |
| Brush | Shell interactiva |
| uutils coreutils | Utilidades de línea de comandos habituales |
| `kpkg` | Índices de paquetes, resolución de dependencias, instalación de paquetes y actualizaciones de la base |
| Runtime glibc | Soporte en tiempo de ejecución para los paquetes de Debian |
| `kvi` | Editor ligero al estilo vi de [uutils-extra](https://github.com/StringManolo/uutils-extra). `vi`, `vim`, `ex` y `view` apuntan a él mediante `kvi-wrapper`; instalar el paquete `vim` de Debian los sustituye |

## musl y glibc

Kyanite usa musl para sus herramientas de Rust enlazadas estáticamente. Esto mantiene las utilidades básicas independientes del runtime glibc.

El rootfs también incluye glibc para que los paquetes de los repositorios de Debian puedan ejecutarse. Así se combina una base compacta con el acceso al ecosistema de paquetes de Debian.

## Instalación de paquetes

`kpkg` descarga paquetes de Debian, verifica los metadatos del repositorio y los hashes de los paquetes, resuelve las dependencias y extrae los paquetes en la raíz de destino.

La configuración de los paquetes se gestiona mediante hooks declarativos de Kyanite. Consulta [Hooks de paquetes](package-hooks.md).

## Actualizaciones de la base

Las actualizaciones de la base de Kyanite son independientes de las actualizaciones normales de paquetes de Debian. Las versiones elegibles de GitHub contienen los archivos y el manifiesto necesarios para actualizar la base conservando los archivos modificados localmente.

Consulta [Versiones](releases.md) y [actualizaciones de la base con kpkg](kpkg.md#updating-the-kyanite-base).

## Modelo de ejecución

Kyanite se distribuye como un sistema de archivos raíz, que usa el kernel del anfitrión a través de su entorno de ejecución, y como imágenes x86_64 arrancables, que traen su propio kernel. Para consideraciones sobre plataformas y aislamiento, consulta [Limitaciones conocidas](limitations.md) y [SECURITY.md](../../SECURITY.md) (en inglés).
