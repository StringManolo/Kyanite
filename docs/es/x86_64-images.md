# Imágenes x86_64

Kyanite también incluye imágenes de disco listas para usar en x86_64: PC, máquinas virtuales y equipos con Windows o Linux. Están publicadas en la release de GitHub [x86_64 images for PC/Windows/Linux, QEMU, VirtualBox, VMware, etc.](https://github.com/StringManolo/Kyanite/releases/tag/qemuTest).

Para las instrucciones paso a paso (VirtualBox, VMware, QEMU, Rufus y memorias USB), consulta la [guía de instalación](installation.md). ¿Buscas los archivos del sistema de archivos raíz (`aarch64` / `x86_64` / `armv7`)? Mira la [guía de instalación](installation.md).

> ⚠️ El instalador incluido en la ISO live **todavía no se ha probado en hardware real** y puede borrar todos tus archivos de forma permanente. Si no sabes lo que haces, no lo ejecutes. Haz antes una copia de seguridad de tus datos.

## ¿Qué archivo necesito?

| Quiero... | Archivo |
|---|---|
| Probar Kyanite en QEMU | `kyanite-x86_64.img` |
| Usar VirtualBox | `kyanite-x86_64.vdi` |
| Usar VMware | `kyanite-x86_64.vmdk` |
| Grabar un USB con Rufus, **sin** firmware | `kyanite-x86_64.img.zip` |
| Grabar un USB para un PC real, **con** firmware | `kyanite-x86_64-hw.img.zip` |
| El típico CD live de Linux (con script de instalación) | `kyanite-x86_64-hw-live.iso` |

## Dos conjuntos de imágenes

| Conjunto | Para | Kernel | Firmware | Archivos |
|---|---|---|---|---|
| **VM** | VirtualBox, VMware, QEMU | Alpine `lts` (o `virt`, un kernel más pequeño solo para máquinas virtuales) | No | `.img`, `.vdi`, `.vmdk`, ISO live |
| **Hardware** | PC reales | Alpine `lts` | `linux-firmware` incluido | `-hw.img`, `-hw-live.iso` |

Ambos conjuntos arrancan en modo BIOS y UEFI, cargan al arrancar los controladores del hardware detectado y permiten elegir la distribución de teclado de la consola (es, de, fr, it, gb, pt, br-abnt2) desde el menú de GRUB. La ISO live incluye un instalador.

En QEMU, usa `-cpu max`: el modelo de CPU por defecto carece de instrucciones que necesitan algunos programas (por ejemplo, el editor).

## Lo que verás

Así arranca Kyanite en QEMU: el menú de GRUB y después el sistema.

<img width="720" height="391" alt="Kyanite GRUB menu in QEMU" src="https://github.com/user-attachments/assets/032289ef-c50f-4e2f-b491-79b66ea7fecb" />

<img width="720" height="395" alt="Kyanite booting in QEMU" src="https://github.com/user-attachments/assets/5f5197f0-e16f-4dba-b45b-0e99b841d2ba" />

## ¿Por qué las imágenes de Rufus están en un zip?

Las imágenes se distribuyen dentro de un zip porque comprimidas pesan un 90 % menos: contienen un disco virtual con más de 500 MB de ceros como almacenamiento extra. Una vez extraídas pueden ocupar hasta 1,6 GB.

## Hardware real (las imágenes `hw`)

El conjunto de imágenes *hardware* está pensado para PC reales e incluye `linux-firmware`.

| Archivo | Qué es |
|---|---|
| `kyanite-x86_64-hw-live.iso` | Sistema live con instalador. Grábalo en un USB con Rufus en modo «DD Image» (o con balenaEtcher / `dd`). Arranca el PC desde él en modo UEFI o BIOS. |
| `kyanite-x86_64-hw.img` | El mismo sistema ya instalado en una imagen de disco. Grábalo en un USB con Rufus en modo «DD Image», o úsalo como disco virtual. |

### Antes de arrancar

- **Secure Boot debe estar desactivado** (el gestor de arranque y el kernel no están firmados).
- Si no ves el disco NVMe/SATA, cambia el modo SATA de RAID/Intel RST a AHCI en la configuración del firmware.
- Distribución de teclado: el menú de GRUB tiene un submenú «keyboard layout» (es, de, fr, it, gb, pt, br-abnt2).

### Instalar desde el sistema live

Ejecuta `/usr/local/sbin/kyanite-install`. Ofrece tres opciones:

1. **Borrar todo el disco** e instalar Kyanite (BIOS y UEFI).
2. **Instalar junto al sistema existente.** Conserva Windows y tus datos. Necesita 2 GiB libres:
   - Reduce antes la partición de Windows desde Windows (Administración de discos).
   - Si el disco está cifrado con BitLocker, suspéndelo primero.
   - Kyanite obtiene su propia partición y el menú de GRUB añade una entrada «Windows». También puedes elegir Windows o Kyanite desde el menú de arranque del firmware.
   - **Disco UEFI + GPT:** reutiliza la partición de sistema EFI existente. Arranca el sistema live en modo UEFI.
   - **Disco BIOS + MBR:** necesita una ranura de partición primaria libre y 1 MiB libre antes de la primera partición. GRUB se instala en el MBR y carga Windows en cadena. Arranca el sistema live en modo BIOS.
3. **Manual.** Particionas los discos tú mismo con `cfdisk` y después eliges la partición del sistema (formateada como ext4) y, en UEFI, la partición de sistema EFI (que se reutiliza). En BIOS con un disco GPT, crea antes una partición «BIOS boot» de 1 MiB.

Todavía no se ofrecen swap ni puntos de montaje adicionales: el init de Kyanite no lee `/etc/fstab`.

### Red

La red Ethernet por cable se configura automáticamente con DHCP al arrancar (dirección, ruta y DNS).

| Comando | Qué hace |
|---|---|
| `kyanite-net` | Reintentar, por ejemplo tras conectar un adaptador de red USB |
| `kyanite-net status` | Mostrar las direcciones, la ruta por defecto y los servidores DNS |

La opción de kernel `kyanite.net=off` desactiva la configuración automática.

### No incluido

- Compatibilidad con Secure Boot.
- Wi-Fi (por ahora solo se configura la red Ethernet por cable).
- Usuarios distintos de `root`.
- Swap y puntos de montaje adicionales (init no lee `/etc/fstab`).
