# Instalación

Kyanite funciona en Android, PC, máquinas virtuales, Linux, Termux y Docker. Elige tu caso:

| Tienes... | Ve a |
| --- | --- |
| Un móvil Android (lo más fácil) | [Android](#android) |
| Un PC o una máquina virtual | [PC o máquina virtual](#pc-o-máquina-virtual) |
| Un sistema Linux, sin root | [Linux](#linux) |
| Termux en Android | [Termux](#termux) |
| Docker | [Docker](#docker) |

## ¿Qué archivos hay?

Kyanite se publica en la [página de Releases](https://github.com/StringManolo/Kyanite/releases). La aplicación de Android va aparte, en las [releases de KyaniteAndroid](https://github.com/StringManolo/KyaniteAndroid/releases/latest).

| Qué | Archivos | Para qué sirve |
| --- | --- | --- |
| Rootfs | `kyanite-rootfs-aarch64.tar.xz` (ARM64), `kyanite-rootfs-x86_64.tar.xz` (AMD64), `kyanite-rootfs-armv7.tar.xz` (ARM de 32 bits) | Linux, Termux y Docker. Kyanite se ejecuta dentro de una carpeta, sin máquina virtual. |
| Imágenes de disco x86_64 | `.img`, `.vdi`, `.vmdk`, `.iso` | Máquinas virtuales y memorias USB. Consulta [imágenes x86_64](x86_64-images.md). |
| Aplicación de Android | `.apk` de 64 y 32 bits | Android |

## Android

La forma más sencilla de empezar en Android es instalar la aplicación. Descarga la versión para tu móvil:

- [Kyanite para Android, 64 bits](https://github.com/StringManolo/KyaniteAndroid/releases/latest/download/Kyanite.apk): la mayoría de los móviles.
- [Kyanite para Android, 32 bits](https://github.com/StringManolo/KyaniteAndroid/releases/latest/download/kyanite_v7.apk): móviles antiguos.

¿No sabes cuál? Prueba primero la de 64 bits y, si Android no la instala, usa la de 32. Algunos móviles tienen procesador de 64 bits pero un Android de 32, y necesitan la segunda. La [web de Kyanite](https://stringmanolo.github.io/KyaniteAndroid/en/) también te recomienda una. La versión de 32 bits no incluye el modo de máquina virtual.

Tienes más información en la [guía de Android](android.md) y en el [repositorio de KyaniteAndroid](https://github.com/StringManolo/KyaniteAndroid).

## PC o máquina virtual

Puedes usar Kyanite en una máquina virtual o arrancar un PC con él desde un USB, tengas el sistema que tengas. Los archivos están en la release de [imágenes x86_64](https://github.com/StringManolo/Kyanite/releases/tag/qemuTest), y en [esta guía](x86_64-images.md) se explica qué es cada uno.

### VirtualBox

1. Descarga `kyanite-x86_64.vdi` e instala [VirtualBox](https://www.virtualbox.org/).
2. Pulsa **Nueva**. Ponle de nombre `Kyanite` y elige el tipo **Linux** y la versión **Other Linux (64-bit)**. Si el asistente ofrece una instalación desatendida, sáltatela.
3. Asígnale al menos 1024 MB de memoria.
4. En el paso del disco duro, elige **Usar un archivo de disco duro virtual existente**, pulsa el icono de la carpeta, pulsa **Añadir** y selecciona `kyanite-x86_64.vdi`.
5. Termina el asistente, selecciona la máquina y pulsa **Iniciar**.

### VMware

1. Descarga `kyanite-x86_64.vmdk` e instala VMware Workstation o VMware Player.
2. Ve a **File → New Virtual Machine** y elige **Custom (advanced)**.
3. Marca **I will install the operating system later**. Como sistema invitado, elige **Linux** y **Other Linux 64-bit** (el nombre exacto cambia según la versión de VMware).
4. Asígnale al menos 1 GB de memoria.
5. Cuando pida el disco, elige **Use an existing virtual disk**, selecciona `kyanite-x86_64.vmdk` y, si lo pregunta, conserva el formato.
6. Termina y pulsa **Power on this virtual machine**.

### QEMU

Descarga `kyanite-x86_64.img.zip` y descomprímelo.

En Linux, ejecuta:

```sh
qemu-system-x86_64 -m 1G -cpu max -drive file=kyanite-x86_64.img,format=raw
```

Si tu procesador y tu kernel lo permiten, añade `-enable-kvm`: irá mucho más rápido.

En Windows, instala QEMU desde la [página oficial de descargas](https://www.qemu.org/download/#windows), abre PowerShell en la carpeta de la imagen y ejecuta:

```powershell
& "C:\Program Files\qemu\qemu-system-x86_64.exe" -m 1G -cpu max -drive file=kyanite-x86_64.img,format=raw
```

Sin aceleración va lento. Si quieres, activa la característica de Windows *Plataforma del hipervisor de Windows* y añade `-accel whpx` al comando.

### USB desde Windows (Rufus)

1. Descarga `kyanite-x86_64-hw-live.iso` (sistema live con instalador) o `kyanite-x86_64-hw.img.zip` (descomprímelo antes), y descarga también [Rufus](https://rufus.ie/).
2. Conecta una memoria USB. **Se borrará todo su contenido.**
3. Abre Rufus. En **Dispositivo** elige tu USB, pulsa **SELECCIONAR** y escoge el archivo (para un `.img`, elige «Todos los archivos» en la ventana).
4. Pulsa **EMPEZAR**. Cuando Rufus pregunte, elige el **modo de imagen DD** y confirma.
5. Reinicia el PC, abre el menú de arranque y arranca desde el USB.

Antes de arrancar un PC real, lee [imágenes x86_64](x86_64-images.md): hay que desactivar Secure Boot.

### USB desde Linux

Descarga `kyanite-x86_64-hw-live.iso` (o `kyanite-x86_64-hw.img.zip` y descomprímelo). Graba el archivo en un USB con balenaEtcher o con `dd`:

```sh
lsblk                                     # localiza tu USB, por ejemplo /dev/sdX
sudo dd if=kyanite-x86_64-hw-live.iso of=/dev/sdX bs=4M status=progress conv=fsync
```

Sustituye `/dev/sdX` por tu USB. **Se borrará todo su contenido, y si te equivocas de dispositivo puedes perder tus datos.** Antes de arrancar, lee [imágenes x86_64](x86_64-images.md).

## Linux

### PRoot (sin root)

PRoot ejecuta Kyanite dentro de una carpeta, como un usuario normal. Funciona en la mayoría de los sistemas Linux (el anfitrión debe permitir `ptrace`).

1. Instala `proot` con tu gestor de paquetes. En Debian o Ubuntu: `sudo apt install proot`.
2. En la [página de Releases](https://github.com/StringManolo/Kyanite/releases), descarga el archivo de tu arquitectura:

| Arquitectura | Archivo |
| --- | --- |
| ARM64 | `kyanite-rootfs-aarch64.tar.xz` |
| AMD64 | `kyanite-rootfs-x86_64.tar.xz` |
| ARM de 32 bits | `kyanite-rootfs-armv7.tar.xz` |

Descarga también sus archivos `.sha256` y `.sha256.sig`.

3. En la carpeta de las descargas, comprueba la suma SHA256:

```sh
sha256sum -c kyanite-rootfs-aarch64.tar.xz.sha256
```

Usa el nombre que corresponda a tu archivo. Para verificar además la firma Ed25519, sigue las instrucciones de [verificación de releases](../../SECURITY.es.md#verificar-las-releases).

4. Crea una carpeta y extrae el archivo:

```sh
mkdir kyanite
tar -xpf kyanite-rootfs-aarch64.tar.xz -C kyanite
```

5. Arranca Kyanite. Un comando básico es este:

```sh
proot --kill-on-exit --link2symlink -0 -r kyanite \
  -b /dev -b /proc -b /sys \
  -w /root \
  /usr/bin/env -i \
    HOME=/root USER=root LOGNAME=root \
    TERM=xterm-256color COLORTERM=truecolor LANG=C.UTF-8 \
    PATH=/usr/local/sbin:/usr/local/bin:/usr/sbin:/usr/bin:/sbin:/bin \
    /bin/sh -l
```

Según el sistema anfitrión, puede que necesites montar más rutas.

Si prefieres arrancar Kyanite como sistema completo, ve a [PC o máquina virtual](#pc-o-máquina-virtual).

## Termux

Necesitas [Termux](https://termux.dev/), instalado desde F-Droid o desde las releases de Termux en GitHub.

### proot-distro (recomendado)

Requiere PRoot-Distro 5 o posterior. Lo más rápido es el script de instalación: descarga el archivo adecuado para tu móvil, comprueba su SHA256, instala Kyanite y crea el comando `kyanite`.

```sh
pkg update && pkg upgrade
curl -fsSL https://raw.githubusercontent.com/StringManolo/Kyanite/main/install-termux.sh -o install-termux.sh
sh install-termux.sh
```

Después, escribe `kyanite` para abrir una shell o `kyanite COMANDO` para ejecutar un solo comando.

Lo mismo, paso a paso:

```sh
pkg install proot-distro curl
ARCH=aarch64        # usa armv7 en un móvil de 32 bits
curl -LO https://github.com/StringManolo/Kyanite/releases/latest/download/kyanite-rootfs-$ARCH.tar.xz
curl -LO https://github.com/StringManolo/Kyanite/releases/latest/download/kyanite-rootfs-$ARCH.tar.xz.sha256
sha256sum -c kyanite-rootfs-$ARCH.tar.xz.sha256
proot-distro install ./kyanite-rootfs-$ARCH.tar.xz --name kyanite
proot-distro login kyanite --isolated --fix-low-ports
```

Para crear el comando `kyanite` a mano:

```sh
cat > "$PREFIX/bin/kyanite" <<LAUNCHER
#!$PREFIX/bin/sh
if [ "\$#" -eq 0 ]; then
  exec proot-distro login kyanite --isolated --fix-low-ports
else
  exec proot-distro login kyanite --isolated --fix-low-ports -- "\$@"
fi
LAUNCHER
chmod 755 "$PREFIX/bin/kyanite"
```

Para desinstalarlo: `proot-distro remove kyanite && rm "$PREFIX/bin/kyanite"`.

### QEMU

Es experimental y lento, porque QEMU emula un PC completo para ejecutar la imagen x86_64.

```sh
pkg install qemu-system-x86-64-headless unzip curl
curl -LO https://github.com/StringManolo/Kyanite/releases/download/qemuTest/kyanite-x86_64.img.zip
unzip kyanite-x86_64.img.zip
qemu-system-x86_64 -m 1G -cpu max -drive file=kyanite-x86_64.img,format=raw -vnc 127.0.0.1:0
```

Abre un visor VNC en el móvil y conéctate a `127.0.0.1:5900`.

Si prefieres una ventana gráfica en lugar de VNC, así lo tiene montado el autor:

1. Instala Termux y Termux:X11.
2. En Termux, ejecuta: `termux-x11 :0 -listen tcp -ac`
3. En [KyaniteAndroid](https://github.com/StringManolo/KyaniteAndroid), con un sistema Alpine, ejecuta:

```sh
apk add qemu-ui-gtk
unset SDL_VIDEODRIVER
export DISPLAY=127.0.0.1:0
qemu-system-x86_64 -m 1G -cpu max -drive file=kyanite-x86_64.img,format=raw -display gtk -vga std
```

4. Abre la aplicación Termux:X11.

## Docker

Es experimental. Usa el archivo que corresponda a tu procesador (`aarch64` en equipos ARM como los Mac con Apple Silicon). Antes, descárgalo y comprueba su suma como en los pasos de [Linux](#linux).

```sh
docker import kyanite-rootfs-x86_64.tar.xz kyanite
docker run --rm -it kyanite /bin/sh -l
```

## Qué pasa al arrancar

`/bin/sh` es un enlace simbólico a `/sbin/init`. Cuando el lanzador ejecuta `/bin/sh`, el init de Kyanite abre una sesión: inicias sesión y se abre Brush como shell. En el primer arranque interactivo, si todavía no hay ningún usuario normal, un asistente te propone crearlo. Cuando un programa llama a `sh -c`, ejecuta un script o envía comandos a `sh`, init se los pasa directamente a Brush, así que los scripts se comportan como esperas.

Para saber más sobre la shell, consulta la [guía de uso](usage.md).
