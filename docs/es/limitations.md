# Limitaciones conocidas

Lo que puede afectar a la compatibilidad o comportarse de forma distinta a la que esperas.

## Plataforma

- Kyanite se distribuye de dos formas:
  - **Rootfs** (`aarch64`, `x86_64`, `armv7`). No traen kernel: usan el del anfitrión, normalmente mediante PRoot (Android, Termux) o un contenedor.
  - **Imágenes x86_64** (discos virtuales, imagen para hardware real y live ISO). Incluyen kernel e initramfs de Alpine (`lts`, o `virt` en el juego para VM) y GRUB. Consulta [imágenes x86_64](x86_64-images.md).
- En las imágenes, el kernel, el initramfs y los módulos quedan fuera de los archivos de la base.
- El rootfs se ha probado con [KyaniteAndroid](https://github.com/StringManolo/KyaniteAndroid).
- En Termux se puede instalar con `proot-distro` (consulta la [instalación](installation.md#termux)). udocker aún necesita más pruebas.
- Desde Android 8, las aplicaciones no pueden leer algunos archivos de `/proc`. Puede que el lanzador tenga que sustituirlos.

## Imágenes x86_64

- No admiten Secure Boot: ni el cargador ni el kernel están firmados.
- La red por cable se configura sola (DHCP). El Wi-Fi solo está en las imágenes de hardware y no admite redes 802.1X.
- El init de Kyanite no lee `/etc/fstab`, así que no hay swap ni puntos de montaje adicionales.
- Se generan a partir de la última release del rootfs, no del commit actual.

## Gestor de paquetes

- `kpkg` no ejecuta los scripts de Debian (`preinst`, `postinst`, `prerm`, `postrm`). Los paquetes que los necesitan requieren un hook de Kyanite o configuración manual.
- `Recommends` y `Suggests` no se instalan automáticamente.
- Los componentes preinstalados se actualizan con las releases de Kyanite, no como paquetes.
- La glibc del rootfs es la de Debian stable en el momento de compilarlo. `kpkg` la da por instalada y no la actualiza, así que solo cambia con una nueva release.

## Certificados

`update-ca-certificates` es una implementación propia que genera `/etc/ssl/certs/ca-certificates.crt`, pero no crea los enlaces `<hash>.0` que usan las aplicaciones basadas en `CApath`.

## Shell e init

`/bin/sh` apunta al init de Kyanite. Cuando no es el PID 1, init pasa `sh -c`, los scripts y las tuberías directamente a Brush. Brush no es idéntico a otras shells, así que conviene probar los scripts que dependan de comportamientos de `dash` o `bash`. Los scripts del MOTD se ejecutan con `/bin/brush`.

## Seguridad y aislamiento

Con PRoot, Kyanite no es una máquina virtual ni una barrera de seguridad propia: comparte el kernel del anfitrión y depende de cómo se lance. Las imágenes x86_64 tienen su kernel, pero todavía no se han reforzado ni auditado para entornos hostiles.

El modelo de amenazas y cómo informar de problemas están en [SECURITY.es.md](../../SECURITY.es.md).
