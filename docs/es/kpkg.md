# kpkg

`kpkg` es el gestor de paquetes de Kyanite. Instala paquetes de los repositorios de Debian con comandos al estilo de `apk`. También tiene un modo compatible con `apt`, y `apk` funciona como alias de la shell.

## Para empezar

```sh
kpkg update
kpkg search curl
kpkg add curl
kpkg info curl
```

## Comandos

| Comando | Qué hace |
| --- | --- |
| `kpkg update` | Descarga y verifica los índices, y busca actualizaciones de la base |
| `kpkg search <término>` | Busca en nombres y descripciones |
| `kpkg add <paquete>...` | Instala paquetes y sus dependencias |
| `kpkg del <paquete>...` | Desinstala paquetes |
| `kpkg purge <paquete>...` | Desinstala paquetes, incluidos sus archivos de configuración modificados |
| `kpkg autoremove` | Elimina dependencias que ya no se usan |
| `kpkg upgrade` | Aplica la actualización pendiente de la base y actualiza los paquetes |
| `kpkg fix <paquete>...` | Reinstala paquetes para repararlos |
| `kpkg info [paquete]` | Muestra información de un paquete |
| `kpkg list [patrón]` | Lista los paquetes disponibles |
| `kpkg policy <paquete>...` | Muestra la versión instalada y la candidata |
| `kpkg configure [paquete]...` | Vuelve a ejecutar los hooks de configuración |
| `kpkg audit` | Comprueba los archivos instalados contra sus sumas SHA256 |
| `kpkg cache clean` | Borra los paquetes descargados |
| `kpkg cache size` | Muestra cuánto ocupa la caché |
| `kpkg base` | Muestra la versión de la base y si hay actualización pendiente |
| `kpkg kernel [status\|upgrade]` | Muestra el estado del kernel o lo actualiza (solo imágenes x86_64) |
| `kpkg depends <paquete>...` | Muestra las dependencias |
| `kpkg rdepends <paquete>...` | Muestra qué paquetes instalados lo necesitan |
| `kpkg version` | Muestra los paquetes que se pueden actualizar |
| `kpkg clean` | Lo mismo que `kpkg cache clean` |

`kpkg info` admite además estas consultas:

- `-L`: lista los archivos
- `-W`: muestra a qué paquete pertenece una ruta
- `-R`: muestra las dependencias
- `-r`: muestra las dependencias inversas

Para ver la sintaxis exacta de tu versión:

```sh
kpkg --help
```

## Modo compatible con apt

`apt`, `apt-get` y `apt-cache` son enlaces simbólicos a `kpkg`.

Si lo invocas con uno de esos nombres, o con `KPKG_SYNTAX=apt`, muestra la ayuda al estilo de `apt` y pide confirmación antes de hacer cambios. Con `-y` no pregunta.

```sh
apt update
apt install curl
apt remove curl
apt autoremove
apt list --installed
apt show curl
```

Un alias como `alias apt=kpkg` no cambia el nombre del ejecutable. Para activar el modo `apt` con un alias, usa:

```sh
alias apt='KPKG_SYNTAX=apt kpkg'
```

## Opciones

| Opción | Qué hace |
| --- | --- |
| `-s`, `--simulate` | Muestra lo que haría, sin cambiar nada |
| `-f`, `--force` | Sobrescribe archivos ajenos o sin propietario e ignora las dependencias inversas |
| `-y`, `--yes` | No pide confirmación en modo `apt` |
| `--root <carpeta>` | Trabaja sobre otra raíz (por defecto, `/`) |
| `--arch <arquitectura>` | Arquitectura de Debian |
| `--mirror <url>` | Espejo de Debian |
| `--security-mirror <url>` | Espejo de seguridad de Debian |
| `--suite <nombre>` | Suite de Debian (por defecto, `stable`) |
| `--keyring <archivo>` | Usa otro llavero OpenPGP |
| `--no-security` | Desactiva el repositorio `<suite>-security` |
| `-V`, `--version` | Muestra la versión de `kpkg` |

Con `KPKG_DEBUG=1` se muestran detalles sobre las claves OpenPGP y la verificación de firmas.

## Repositorios y versiones

El índice se construye con `stable`, `stable-updates` y `stable-security` de Debian. De cada paquete, `kpkg` elige la versión más alta.

Los metadatos se verifican con OpenPGP. De cada paquete descargado se comprueban el tamaño y el SHA256 del índice firmado antes de guardarlo en su destino.

La resolución de dependencias admite:

- `Pre-Depends`
- `Depends`, con alternativas (`a | b`) y restricciones de versión
- Paquetes virtuales mediante `Provides`
- `Conflicts` y `Breaks`

Las versiones se comparan con el mismo algoritmo que `dpkg`.

## Configuración de paquetes

Kyanite configura los paquetes con hooks declarativos. Consulta la [guía de hooks](package-hooks.md).

## Estado y caché

El estado se guarda en `/var/lib/kpkg` y los `.deb` descargados, en `/var/cache/kpkg/pkgs`. Los paquetes no pueden escribir en la base de datos ni en las carpetas de hooks. Un bloqueo impide que se ejecuten dos `kpkg` a la vez y se libera solo si se interrumpe.

Los paquetes que ya vienen en la base figuran en `/etc/kpkg/assume-installed` para que no se instalen de nuevo.

## Actualizar la base de Kyanite

`kpkg update` busca la última release válida de Kyanite en GitHub. `kpkg upgrade` la aplica y, además, actualiza los paquetes instalados.

Solo se tienen en cuenta las etiquetas `vX.Y.Z`. Las compilaciones de desarrollo, identificadas por un hash o por la salida de `git describe`, no sirven para actualizaciones automáticas.

El actualizador verifica la firma y el SHA256, desempaqueta en una carpeta temporal y aplica los archivos según un manifiesto. Los archivos que hayas modificado se conservan, y la versión nueva se guarda al lado con el sufijo `.kyanite-new`.

El `CHANGELOG` de la release describe las operaciones necesarias para los cambios que no son una simple actualización de archivos.

## Actualizar el kernel

En las imágenes x86_64 (la imagen de disco y los sistemas instalados), el kernel de Alpine está junto a GRUB, fuera del rootfs, así que la actualización de la base no llega a él. `kpkg` lo actualiza aparte:

```sh
kpkg update          # avisa si hay un kernel más nuevo
kpkg upgrade         # actualiza base, kernel y paquetes
kpkg kernel          # kernel en uso, instalado y anterior, y dónde están los archivos
kpkg kernel upgrade  # solo el kernel
```

El kernel procede de la release `kernel-updates`, que se compila a diario a partir de `linux-lts` de Alpine (o `linux-virt`, según el que uses). Primero se verifica el manifiesto, firmado con la clave de Kyanite; después se comprueba el paquete contra el SHA256 firmado y se extrae con el mismo extractor reforzado de los paquetes. Solo se instala si es más nuevo que el actual.

Qué cambia en el disco:

- Los módulos nuevos van a `/lib/modules/<versión>`. El kernel en marcha conserva los suyos hasta que reinicies.
- El kernel y el initramfs anteriores se guardan como `vmlinuz.old` e `initramfs.old`, y GRUB añade la entrada **Kyanite (previous kernel)**. Si el nuevo no arranca, elige esa.
- En sistemas instalados antes de esta función, la entrada se añade a su `grub.cfg` (se guarda una copia como `grub.cfg.kpkg-bak`).
- Se borran los módulos anteriores a los kernels en uso, nuevo y previo.

El kernel nuevo se usa tras reiniciar. La actualización se omite con PRoot, en el live ISO, con `--root` y en aarch64, y `kpkg kernel` explica por qué. La partición de arranque se busca en el mismo disco que la raíz y solo se monta mientras se copian los archivos. El firmware (`linux-firmware`) no se actualiza así.
