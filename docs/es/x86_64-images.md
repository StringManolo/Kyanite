# Imágenes x86_64

Kyanite ofrece imágenes de disco listas para usar en PC y máquinas virtuales x86_64, tanto si usas Windows como Linux. Están en la release de [imágenes x86_64](https://github.com/StringManolo/Kyanite/releases/tag/qemuTest).

Las instrucciones paso a paso para VirtualBox, VMware, QEMU y USB, y también para usar el rootfs (`aarch64`, `x86_64`, `armv7`), están en la [guía de instalación](installation.md).

## ¿Qué archivo necesito?

| Quiero... | Archivo |
|---|---|
| Probar Kyanite en QEMU | `kyanite-x86_64.img.zip` (descomprímelo antes) |
| Usar VirtualBox | `kyanite-x86_64.vdi` |
| Usar VMware | `kyanite-x86_64.vmdk` |
| Grabar un USB con Rufus, **sin** firmware | `kyanite-x86_64.img.zip` |
| Grabar un USB para un PC real, **con** firmware | `kyanite-x86_64-hw.img.zip` |
| Un live CD de los de siempre, con instalador | `kyanite-x86_64-hw-live.iso` |

## Dos juegos de imágenes

| Juego | Para | Kernel | Firmware | Archivos |
|---|---|---|---|---|
| **VM** | VirtualBox, VMware, QEMU | `lts` de Alpine (o `virt`, más pequeño y solo para máquinas virtuales) | No | `.img`, `.vdi`, `.vmdk`, live ISO |
| **Hardware** | PC reales | `lts` de Alpine | Incluye `linux-firmware` | `-hw.img`, `-hw-live.iso` |

Los dos arrancan en modo BIOS y UEFI, cargan los controladores del hardware detectado y permiten elegir el teclado de la consola (es, de, fr, it, gb, pt, br-abnt2) en el menú de GRUB. El live ISO incluye un instalador.

En QEMU, usa `-cpu max`: el modelo de CPU predeterminado carece de instrucciones que necesitan algunos programas, como el editor.

## Cómo se ve

Así arranca Kyanite en QEMU: primero el menú de GRUB y después el sistema.

<img width="720" height="391" alt="Menú de GRUB de Kyanite en QEMU" src="https://github.com/user-attachments/assets/032289ef-c50f-4e2f-b491-79b66ea7fecb" />

<img width="720" height="395" alt="Kyanite arrancando en QEMU" src="https://github.com/user-attachments/assets/5f5197f0-e16f-4dba-b45b-0e99b841d2ba" />

## ¿Por qué las imágenes para Rufus vienen en un zip?

Comprimidas ocupan cerca de un 90 % menos: contienen un disco virtual con más de 500 MB de ceros como espacio extra. Una vez extraídas pueden ocupar hasta 1,6 GB.

## Hardware real (imágenes `hw`)

Están pensadas para PC reales e incluyen `linux-firmware`.

| Archivo | Qué es |
|---|---|
| `kyanite-x86_64-hw-live.iso` | Sistema live con instalador. Grábalo en un USB con Rufus en modo «imagen DD» (o con balenaEtcher o `dd`) y arranca el PC en modo UEFI o BIOS. |
| `kyanite-x86_64-hw.img` | El mismo sistema ya instalado en una imagen de disco. Grábalo en un USB con Rufus en modo «imagen DD» o úsalo como disco virtual. |

### Antes de arrancar

- **Desactiva Secure Boot**: ni el cargador ni el kernel están firmados.
- Si no aparece el disco NVMe o SATA, cambia en la configuración del firmware el modo SATA de RAID/Intel RST a AHCI.
- El teclado se elige en el submenú «keyboard layout» de GRUB.

### Instalar desde el sistema live

Ejecuta `/usr/local/sbin/kyanite-install`. Ofrece tres opciones:

1. **Borrar todo el disco** e instalar Kyanite (BIOS y UEFI).
2. **Instalar junto al sistema actual.** Conserva Windows y tus datos. Necesita 2 GiB libres:
   - Antes, reduce la partición de Windows desde Windows (Administración de discos).
   - Si el disco está cifrado con BitLocker, suspéndelo primero.
   - Kyanite tiene su propia partición y GRUB añade una entrada «Windows». También puedes elegir el sistema desde el menú de arranque del firmware.
   - **Disco UEFI + GPT:** se reutiliza la partición EFI existente. Arranca el sistema live en modo UEFI.
   - **Disco BIOS + MBR:** se necesita una partición primaria libre y 1 MiB libre antes de la primera partición. GRUB se instala en el MBR y carga Windows. Arranca el sistema live en modo BIOS.
3. **Manual.** Particionas tú con `cfdisk` y eliges la partición del sistema (se formatea en ext4) y, en UEFI, la partición EFI (se reutiliza). En BIOS con disco GPT, crea antes una partición «BIOS boot» de 1 MiB.

Todavía no se ofrecen swap ni puntos de montaje adicionales, porque el init de Kyanite no lee `/etc/fstab`.

### Red

La red por cable se configura sola al arrancar mediante DHCP (dirección, ruta y DNS).

| Comando | Qué hace |
|---|---|
| `kyanite-net` | Vuelve a intentarlo, por ejemplo tras conectar un adaptador USB |
| `kyanite-net status` | Muestra direcciones, ruta predeterminada y servidores DNS |

La opción del kernel `kyanite.net=off` desactiva la configuración automática.

### Wi-Fi

Solo en las imágenes de hardware, que incluyen el firmware y las herramientas. Al arrancar, Kyanite se conecta solo a una red que hayas guardado, sin retrasar el inicio.

| Comando | Qué hace |
|---|---|
| `kyanite-wifi scan` | Lista las redes al alcance |
| `kyanite-wifi connect SSID` | Se conecta y recuerda la red. Pide la contraseña si hace falta (`--open` fuerza una red abierta). No se admiten contraseñas como argumento |
| `kyanite-wifi list` / `kyanite-wifi forget SSID` | Muestra las redes guardadas / olvida una |
| `kyanite-wifi status` | Estado de la conexión y direcciones |
| `kyanite-wifi country ES` | País (dos letras). Determina qué canales se pueden usar; configúralo si tu red no aparece |
| `kyanite-wifi start` / `kyanite-wifi stop` | Inicia o detiene la conexión a mano |

- Admite redes abiertas y WPA2/WPA3 con contraseña, pero no las que piden usuario y certificado (802.1X).
- Las redes guardadas están en `/etc/kyanite/wifi.conf`, que solo puede leer root. En el sistema live se pierden al cerrarlo; el instalador conserva las guardadas durante la sesión.
- Si hay cable y Wi-Fi a la vez, se usa el cable.
- Si hay varias interfaces Wi-Fi, elige una con `-i INTERFAZ`.
- La opción del kernel `kyanite.wifi=off` desactiva la conexión automática.
- En un script, pasa la contraseña por la entrada estándar: `printf '%s\n' "$PASS" | kyanite-wifi connect SSID`.

### Actualizar el kernel

Los sistemas instalados y la imagen de disco actualizan el kernel desde dentro con `kpkg upgrade` (consulta [kpkg](kpkg.md#actualizar-el-kernel)). El kernel anterior queda en el menú de GRUB por si el nuevo no arranca. El live ISO es de solo lectura: para tener un kernel más nuevo, descarga una ISO más reciente.

### Qué no incluyen

- Compatibilidad con Secure Boot.
- Swap ni puntos de montaje adicionales.
