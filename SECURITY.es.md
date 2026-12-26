# Política de seguridad

Idiomas: [English](SECURITY.md) · [Русский](SECURITY.ru.md) · [简体中文](SECURITY.zh-CN.md). Si una traducción difiere de la versión en inglés, prevalece la inglesa.

## Alcance

Este documento cubre los componentes desarrollados en este repositorio (`kyanite-init`, `kpkg`, los scripts de arranque e instalación de las imágenes x86_64 y los flujos que compilan el rootfs y las imágenes) y la forma en que Kyanite ensambla componentes de terceros. Las vulnerabilidades de otros proyectos (Brush, uutils coreutils, glibc, el kernel y el firmware de Alpine, paquetes de Debian) deben notificarse a esos proyectos; avísanos también si Kyanite incluye una versión afectada.

## Cómo notificar una vulnerabilidad

**No** abras una incidencia pública para un problema de seguridad.

Usa el aviso privado de GitHub: entra en la pestaña **Security** del repositorio y elige **Report a vulnerability**. Incluye:

- Una descripción del problema y sus consecuencias
- Pasos para reproducirlo o una prueba de concepto
- Versión, arquitectura y entorno afectados (por ejemplo, proot en Android o una imagen x86_64 en una máquina virtual)

Es el único canal para notificar y no se prometen plazos de respuesta ni de corrección.

## Objetivos de seguridad

- Reducir la superficie de ataque del sistema base con implementaciones en Rust, seguras en memoria, del init, el gestor de paquetes, la shell y las utilidades básicas.
- Mantener la base lo bastante pequeña para poder auditarla.
- Instalar paquetes de forma conservadora: descargas verificadas, extracción restringida y ninguna ejecución de código arbitrario durante la instalación.
- Autenticar todo lo que llega al sistema: los metadatos del repositorio (OpenPGP) y las actualizaciones de la base (Ed25519).

## Auditoría de seguridad

Todo el repositorio se auditó con Claude Opus 5.5 y ChatGPT 6.1 (Terra y Sol), todos con un nivel de razonamiento alto, y se corrigieron las vulnerabilidades encontradas. Fue una auditoría asistida por IA.

## Modelo de amenazas

Kyanite se ejecuta en dos tipos de entorno con propiedades de seguridad muy distintas.

**Rootfs con `proot` (por ejemplo, en Termux) o en un contenedor.** Ten en cuenta lo que implica:

- `proot` es una capa de compatibilidad basada en `ptrace`, no una barrera de seguridad. Kyanite no aísla el rootfs del resto de los datos del usuario del anfitrión.
- El usuario «root» dentro del rootfs no es root en el anfitrión.
- Las protecciones de Kyanite se centran en la integridad de lo que se instala en el rootfs y en reducir los errores de memoria del sistema base.

**Imágenes x86_64 (máquinas virtuales y PC).** Kyanite ejecuta su propio kernel, pero las imágenes todavía no están reforzadas:

- Las que incluyen KyaniteAuth empiezan en `login`, y los usuarios normales pueden usar `sudo`. Un sistema live que aún no tiene usuarios normales entra automáticamente como `root`, así que quien acceda a su consola tiene control total.
- No admiten Secure Boot: ni el cargador ni el kernel están firmados.
- El kernel, el initramfs, los módulos y el firmware vienen de Alpine y quedan fuera de los archivos que gestiona `kpkg`.
- Los discos no están cifrados.
- Wi-Fi (imágenes de hardware): `wpa_supplicant` se ejecuta como root, sin aislamiento. Viene de Alpine, con sus propias bibliotecas, y `kpkg upgrade` no lo actualiza. Las redes guardadas están en `/etc/kyanite/wifi.conf` (solo lo lee root) con las contraseñas en texto claro, en un disco sin cifrar. El sistema se conecta solo a las redes guardadas, así que un punto de acceso que copie el nombre de una puede atraer la conexión.

Usar Rust reduce clases enteras de errores de memoria, pero no deja un programa libre de vulnerabilidades: siguen importando los errores de lógica, los bloques `unsafe` y las dependencias.

## Protecciones de kpkg

Índice de paquetes:

- `InRelease` se verifica con OpenPGP contra el llavero del archivo de Debian incluido en el rootfs. Ante la duda, se rechaza: sin llavero o con una firma no válida no se usa nada del espejo. Solo se interpreta el texto firmado, nunca el archivo en bruto.
- El `Release` firmado debe corresponder a la suite pedida, no estar caducado (`Valid-Until`) y no ser más antiguo que el último aceptado (protección contra repetición y retroceso).
- `Packages.xz` se comprueba contra el tamaño y el hash del release firmado; la descompresión tiene límites para que un índice malicioso no agote la memoria ni el disco.
- Los nombres de paquete, versiones, nombres de archivo y hashes del índice se validan antes de usarse. Los archivos deben estar bajo `pool/` y no pueden contener `..`.
- En las suites estables, `<codename>-security` es obligatoria: si no se puede descargar y verificar, `kpkg update` falla en lugar de omitir en silencio las actualizaciones de seguridad (`--no-security` la desactiva expresamente). Se elige la versión más alta entre `stable`, `stable-updates` y `stable-security`.
- El verificador OpenPGP es una implementación pequeña y específica (claves y firmas RSA con SHA-256/384/512, que es lo que usa Debian); la operación RSA la hace el crate `rsa`.

Descarga de paquetes:

- Cada `.deb` se descarga por flujo con un límite de tamaño (el que indica el índice firmado), se escribe en un archivo temporal y solo pasa a la caché si su SHA256 coincide con el del índice. Si no coincide, la operación se aborta con una alerta de seguridad.

Extracción:

- Las rutas se normalizan y deben quedar dentro de la raíz de destino; se comprueba cómo se resuelven los enlaces simbólicos para que ninguno desvíe una escritura fuera de ella.
- Se rechazan los enlaces cuyo destino saldría de la raíz.
- Hay límites de tamaño por entrada y por paquete contra las bombas de descompresión.
- Nunca se aplican los bits setuid, setgid ni sticky.
- Los archivos se extraen primero en ubicaciones temporales y se colocan después con renombrados atómicos.
- No se sobrescriben archivos de otro paquete o sin propietario salvo con `--force`.

Funcionamiento:

- No se ejecutan los scripts de Debian (`preinst`, `postinst`, `prerm`, `postrm`).
- Un bloqueo `flock()` impide que dos `kpkg` simultáneos corrompan la base de datos. El kernel lo libera si `kpkg` falla o se interrumpe.
- Los paquetes no pueden escribir en las carpetas de hooks (`/usr/share/kpkg/hooks`, `/etc/kpkg/hooks.d`) ni en la base de datos (`/var/lib/kpkg`).
- `kpkg audit` compara cada archivo instalado con el SHA256 anotado al instalarlo e informa de los modificados (`M`) o borrados (`D`).

Hooks:

- La configuración de cada paquete se hace con hooks declarativos, nunca ejecutando sus scripts. Un hook solo dispone de un conjunto cerrado de acciones, limitadas a la raíz de destino (rutas normalizadas y destinos de enlaces comprobados; sin modos setuid, setgid ni sticky; nunca se borran carpetas). Las carpetas de hooks merecen la misma confianza que cualquier otra configuración de root.

Actualizaciones del kernel (imágenes x86_64):

- El manifiesto del kernel va firmado con la clave de releases de Kyanite y se verifica primero; después el paquete se comprueba contra el SHA256 firmado y se extrae con las mismas restricciones que los paquetes.
- Solo se instala un kernel más nuevo. El anterior se conserva, con su propia entrada en GRUB.

Actualizaciones de la base:

- `kpkg update` solo ofrece actualizaciones de etiquetas `vX.Y.Z`; las compilaciones de desarrollo nunca se actualizan.
- La suma del release va firmada con Ed25519; `kpkg` verifica la firma con las claves de `/etc/kpkg/kyanite-release.pub` (varias claves permiten rotarlas) y después el SHA256 del archivo, antes de extraer nada. No se permite volver a versiones anteriores.
- El archivo se descomprime en una carpeta intermedia del mismo sistema de archivos, con las mismas restricciones que los paquetes, y cada archivo se vuelve a comprobar contra el manifiesto antes de sustituir al destino.
- Los archivos se reemplazan de forma atómica y la marca de versión se escribe al final, así que una actualización interrumpida continúa en el siguiente `kpkg upgrade`. Los archivos que hayas modificado no se sobrescriben (la versión nueva se guarda como `<archivo>.kyanite-new`) y se omiten los que pertenecen a paquetes de `kpkg`.

## Flujos de compilación e imágenes

Rootfs (`build-rootfs.yml`):

- Las GitHub Actions se fijan al SHA de un commit y Dependabot propone actualizarlas.
- La firma Ed25519 de la suma solo se genera para etiquetas `vX.Y.Z`. Los archivos de otras compilaciones no van firmados ni sirven para actualizar.

Imágenes (`build-image.yml`, manual):

- Se construyen a partir del último rootfs x86_64 publicado, no del commit actual. El flujo comprueba su `.sha256`, pero no la firma Ed25519, y si falta el `.sha256` solo avisa y continúa.
- El kernel, el initramfs, los módulos y el firmware se instalan con `apk` de Alpine, que verifica los paquetes con las claves de Alpine. Kyanite no fija ni revisa esos paquetes.
- Los archivos de imagen publicados (`.img`, `.vdi`, `.vmdk`, `.iso`) todavía no tienen suma ni firma propias.

## Autocompletado con IA en `kvi`

El rootfs configura `kvi` con un servicio de autocompletado del proyecto (`kvi-ai.netlify.app`) y una clave pública gratuita que exporta `.bashrc`. Las sugerencias automáticas vienen desactivadas (`ai_auto=off`). Cuando pides un autocompletado o activas las sugerencias, se envía a ese servicio texto del archivo que estás editando. Para usar otro proveedor, edita `~/.kvi/config`.

## Limitaciones conocidas

Son carencias conocidas, recogidas en la hoja de ruta.

| Limitación | Consecuencia | Estado |
|---|---|---|
| No se admite Secure Boot | El cargador y el kernel no están firmados, así que la cadena de arranque no está protegida contra manipulaciones | Abierta |
| Los discos de las imágenes no están cifrados | Quien tenga acceso físico al disco puede leerlo | Abierta |
| `wpa_supplicant` y sus bibliotecas (musl, OpenSSL) vienen de Alpine y `kpkg upgrade` no los actualiza | Las correcciones de seguridad del Wi-Fi requieren una imagen nueva | Abierta |
| Las contraseñas Wi-Fi se guardan en texto claro en `/etc/kyanite/wifi.conf` (solo root) | Quien acceda al disco puede leerlas (no está cifrado) | Abierta |
| La conexión a redes guardadas es automática, incluidas las abiertas | Un punto de acceso falso con el mismo nombre puede atraer la conexión | Intencionado |
| Las imágenes publicadas no tienen suma ni firma | No se puede autenticar una imagen descargada | Abierta |
| `build-image.yml` solo verifica el SHA256 del rootfs y, si falta, solo avisa | Un rootfs manipulado podría acabar en una imagen | Abierta |
| `--mirror` admite direcciones `http://` | Los metadatos van firmados, así que un atacante de red no puede falsificar paquetes, pero sí ver lo que descargas y retener actualizaciones (un índice antiguo solo se detecta por `Valid-Until` y las fechas). Es preferible HTTPS | Abierta |
| No se comprueban la caducidad ni la revocación de claves | Una clave de Debian comprometida o retirada sigue siendo de confianza hasta que se actualice el llavero del rootfs | Abierta |
| La clave que firma las actualizaciones está en un secreto de GitHub Actions | Quien comprometa los flujos o los secretos del repositorio puede firmar una versión maliciosa | Abierta |
| La primera instalación confía en el rootfs descargado | `/etc/kpkg/kyanite-release.pub` y el llavero de Debian forman parte del rootfs, así que la primera descarga se fía de HTTPS y de los archivos `.sha256` y `.sig` | Intencionado |
| Las actualizaciones de la base no se revierten solas | Se pueden repetir y reanudar, pero una versión defectuosa hay que corregirla con otra más nueva | Abierta |
| Solo se configuran los paquetes que tienen hook | Otros paquetes que necesiten configuración pueden quedar sin ella | Abierta |
| No se ejecutan los scripts de Debian | No es una vulnerabilidad en sí, pero algunos paquetes pueden quedar sin configurar | Intencionado |
| Se confía en `/etc/kpkg/assume-installed` | Quien pueda escribir ese archivo puede hacer que `kpkg` omita dependencias | Intencionado |
| `kpkg upgrade` no actualiza los componentes preinstalados (binarios musl estáticos, `libc6`, `kvi`...) | Sus correcciones requieren una nueva versión firmada del rootfs | Mitigada (actualizaciones de la base), pero hay que publicarla |

## Versiones con soporte

Kyanite aún no ha llegado a la 1.0. Las correcciones de seguridad se aplican en la rama `main` y salen en la siguiente versión; las anteriores no reciben parches.

## Verificar las releases

Cada archivo de rootfs publicado tiene su `.sha256` y una firma Ed25519 de este:

```sh
sha256sum -c kyanite-rootfs-<arch>.tar.xz.sha256

# Verifica la firma con la clave pública de rootfs-overlay/etc/kpkg/kyanite-release.pub
PUBHEX=<clave pública de 64 caracteres hexadecimales>
printf '302a300506032b6570032100%s' "$PUBHEX" | xxd -r -p > release.pub.der
openssl pkeyutl -verify -pubin -inkey release.pub.der -keyform DER -rawin \
  -in kyanite-rootfs-<arch>.tar.xz.sha256 -sigfile kyanite-rootfs-<arch>.tar.xz.sha256.sig
```

El `.sha256` detecta archivos dañados y la firma demuestra su autenticidad. `kpkg upgrade` hace ambas comprobaciones antes de actualizar la base.

Los archivos de las imágenes todavía no van firmados (consulta las limitaciones conocidas).
