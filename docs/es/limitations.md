# Limitaciones conocidas y notas de compatibilidad

Esta página reúne detalles de implementación actuales que pueden afectar a la compatibilidad o al comportamiento esperado. Está pensada como referencia técnica.

## Runtime y plataforma

- Kyanite se distribuye de dos formas:
  - **Archivos del sistema de archivos raíz** (`aarch64`, `x86_64`, `armv7`). No contienen kernel y se ejecutan con el kernel del anfitrión, normalmente mediante PRoot (Android, Termux) o un contenedor.
  - **Imágenes x86_64 arrancables** (discos para máquinas virtuales, una imagen de disco para hardware e ISOs live). Incluyen un kernel de Linux y un initramfs tomados de Alpine (`lts`, o `virt` en el conjunto para VM), además de GRUB. Consulta [Imágenes x86_64](x86_64-images.md).
- En las imágenes arrancables, el kernel, el initramfs y los módulos del kernel están fuera de los archivos de la base de Kyanite. `kpkg upgrade` no los actualiza: hace falta una imagen nueva.
- El rootfs se ha probado a través de [DebianLiveCD4Android](https://github.com/StringManolo/DebianLiveCD4Android).
- `proot-distro` y udocker todavía necesitan más pruebas.
- En Android 8 y posteriores, es posible que las aplicaciones no puedan leer algunos archivos de `/proc`. Puede que los lanzadores tengan que enlazar archivos sustitutos.

## Imágenes x86_64

- El instalador todavía no se ha probado en hardware real. Puede borrar un disco entero.
- Secure Boot no está soportado: el gestor de arranque y el kernel no están firmados.
- Solo la red por cable (Ethernet) se configura automáticamente (DHCP). El Wi-Fi todavía no está soportado.
- Solo existe el usuario `root`.
- El init de Kyanite no lee `/etc/fstab`, así que no hay swap ni puntos de montaje adicionales.
- Las imágenes se construyen a partir de la última release publicada del sistema de archivos raíz, no del commit actual.

## Gestor de paquetes

- `kpkg` no ejecuta los scripts de mantenedor de Debian (`preinst`, `postinst`, `prerm`, `postrm`). Los paquetes que necesiten esas acciones requieren un hook de Kyanite o una configuración manual.
- `Recommends` y `Suggests` no se instalan automáticamente.
- Los componentes preinstalados de la base se actualizan mediante versiones de Kyanite, no mediante las actualizaciones normales de paquetes.
- El runtime glibc del rootfs se toma de Debian stable en el momento de construir el rootfs. `kpkg` lo da por instalado y no lo actualiza, así que solo cambia con un nuevo release de Kyanite.

## Certificados

La implementación nativa de `update-ca-certificates` genera `/etc/ssl/certs/ca-certificates.crt`. No crea los enlaces `<hash>.0` que usan las aplicaciones que dependen de `CApath`.

## Comportamiento de la shell y de init

`/bin/sh` apunta al ejecutable de Kyanite init. Esto forma parte del diseño de arranque actual. Por tanto, un script de paquete que invoque `/bin/sh` puede interactuar con init en lugar de con una shell convencional si se ejecuta fuera de la ruta de arranque prevista. Los scripts de MOTD se ejecutan explícitamente con `/bin/brush`.

La compatibilidad de la shell y el comportamiento de los paquetes que presuponen un `/bin/sh` convencional son áreas pendientes de más pruebas.

## Seguridad y aislamiento

Cuando Kyanite se ejecuta con PRoot, no es una máquina virtual ni una barrera de seguridad de kernel independiente: comparte el kernel del anfitrión y depende del lanzador del anfitrión y de su configuración. Las imágenes x86_64 arrancables ejecutan su propio kernel, pero todavía no están endurecidas ni auditadas para entornos hostiles.

Consulta [SECURITY.md](../../SECURITY.md) (en inglés) para ver el modelo de amenazas, las protecciones y las instrucciones para informar de problemas de seguridad.
