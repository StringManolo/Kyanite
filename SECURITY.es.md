# Política de seguridad

Idiomas: [English](SECURITY.md) · [Русский](SECURITY.ru.md) · [简体中文](SECURITY.zh-CN.md). Si una traducción difiere de la versión en inglés, prevalece la versión en inglés.

## Alcance

Este documento cubre los componentes desarrollados en este repositorio (`kyanite-init`, `kpkg`, los scripts de arranque e instalación de las imágenes x86_64 y los pipelines de construcción del rootfs y de las imágenes) y cómo Kyanite ensambla componentes de terceros. Las vulnerabilidades en proyectos originales (Brush, uutils coreutils, glibc, el kernel y el firmware de Alpine, paquetes de Debian) deben notificarse a esos proyectos; avísanos también si Kyanite incluye una versión afectada.

## Cómo notificar una vulnerabilidad

Por favor, **no** abras una incidencia pública para problemas de seguridad.

Usa el reporte privado de GitHub: ve a la pestaña **Security** del repositorio y elige **Report a vulnerability**. Incluye:

- Una descripción del problema y su impacto
- Pasos para reproducirlo, o una prueba de concepto
- Versión afectada, arquitectura y entorno (por ejemplo, proot en Android, o una imagen x86_64 arrancable en una máquina virtual)

Este es el único canal de reporte y no se promete ningún plazo de respuesta ni de corrección.

## Objetivos de seguridad

- Reducir la superficie de ataque del sistema base usando implementaciones en Rust, seguras en memoria, para init, gestor de paquetes, shell y utilidades básicas.
- Mantener el sistema base pequeño para que pueda auditarse.
- Hacer la instalación de paquetes conservadora: descargas verificadas, extracción restringida y ninguna ejecución de código arbitrario durante la instalación.
- Autenticar todo lo que llega al sistema: los metadatos del repositorio (OpenPGP) y las actualizaciones del sistema base (Ed25519).

## Auditoría de seguridad

Todo el repositorio se auditó con Claude Opus 5.5 y ChatGPT 6.1 (Terra y Sol), todos con un nivel de razonamiento alto, y se corrigieron las vulnerabilidades encontradas. Fue una auditoría asistida por IA.

## Modelo de amenazas

Kyanite se ejecuta en dos tipos de entorno. Sus propiedades de seguridad son muy distintas.

**Sistema de archivos raíz bajo `proot` (por ejemplo en Termux) o en un contenedor.** Ten en cuenta lo que implica:

- `proot` es una capa de compatibilidad basada en `ptrace`, no una barrera de seguridad. Kyanite no añade aislamiento entre el rootfs y el resto de datos del usuario del anfitrión.
- El usuario «root» dentro del rootfs no es root real en el anfitrión.
- Las protecciones de Kyanite se centran en la integridad de lo que se instala en el rootfs y en reducir los errores de seguridad de memoria en el userland base.

**Imágenes x86_64 arrancables (máquinas virtuales y PC reales).** Kyanite ejecuta su propio kernel, pero las imágenes todavía no están endurecidas:

- La consola inicia directamente un shell de root. No hay petición de login ni contraseña, y `root` es el único usuario. Cualquiera con acceso a la consola tiene control total. El login y los usuarios están planeados antes de la 1.0.
- Secure Boot no está soportado: el gestor de arranque y el kernel no están firmados.
- El kernel, el initramfs, los módulos del kernel y el firmware proceden de Alpine y están fuera de los archivos gestionados por `kpkg`. `kpkg upgrade` no los actualiza, así que las correcciones de seguridad del kernel requieren una imagen nueva.
- El instalador de la ISO live puede borrar discos enteros y todavía no se ha probado en hardware real.
- Los discos no están cifrados.

Ejecutar código Rust reduce clases enteras de errores de seguridad de memoria; no hace que un programa esté libre de vulnerabilidades (los errores de lógica, los bloques `unsafe` y las dependencias siguen importando).

## Protecciones en kpkg

Índice de paquetes:

- `InRelease` se verifica con OpenPGP contra el llavero del archivo de Debian incluido en el rootfs. La verificación es fail-closed: sin llavero o con una firma inválida, no se usa nada del mirror. Solo se interpreta el texto firmado, nunca el archivo en bruto.
- El `Release` firmado debe corresponder a la suite solicitada, no debe estar caducado (`Valid-Until`) y no debe ser más antiguo que el último aceptado (protección contra repetición y retroceso).
- `Packages.xz` se comprueba contra el tamaño y el hash indicados en el release firmado; la descompresión está limitada para que un índice malicioso no pueda agotar la memoria ni el disco.
- Los nombres de paquete, versiones, nombres de archivo y hashes leídos del índice se validan antes de usarse. Los nombres de archivo deben estar bajo `pool/` y no pueden contener `..`.
- En las suites estables, `<codename>-security` es obligatoria: si no se puede obtener y verificar, `kpkg update` falla en lugar de descartar en silencio las actualizaciones de seguridad (`--no-security` lo omite de forma explícita). Se selecciona la versión más alta entre `stable`, `stable-updates` y `stable-security`.
- El verificador OpenPGP es una implementación pequeña y específica (claves y firmas RSA con SHA-256/384/512, que es lo que usa Debian); la operación RSA en sí procede del crate `rsa`.

Descarga de paquetes:

- Cada `.deb` se descarga en streaming con un límite de tamaño (el anunciado por el índice firmado), se escribe en un archivo temporal y solo se mueve a la caché cuando su SHA256 coincide con el índice. Una discrepancia aborta la operación con una alerta de seguridad.

Extracción:

- Las rutas se normalizan y deben permanecer dentro de la raíz de destino; se comprueba la resolución de enlaces simbólicos para que un enlace existente no pueda redirigir una escritura fuera de la raíz.
- Se rechazan los enlaces simbólicos cuyo destino escaparía de la raíz.
- Hay límites de tamaño por entrada y por paquete contra las bombas de descompresión.
- Los bits setuid, setgid y sticky nunca se aplican.
- Los archivos se extraen primero a ubicaciones temporales y después se consolidan con renombrados atómicos.
- Los archivos que pertenecen a otro paquete o a ninguno no se sobrescriben salvo con `--force`.

Operación:

- No se ejecuta ningún script de mantenedor (`preinst`, `postinst`, `prerm`, `postrm`).
- Un archivo de bloqueo evita que ejecuciones concurrentes de `kpkg` corrompan la base de datos.
- `kpkg audit` compara cada archivo instalado con el SHA256 registrado al instalarlo e informa de los archivos modificados (`M`) o eliminados (`D`).

Hooks:

- La configuración específica de cada paquete se hace con hooks declarativos, nunca ejecutando scripts del paquete. Un hook solo puede usar un conjunto cerrado de acciones, todas confinadas a la raíz de destino (rutas normalizadas y destinos de enlaces simbólicos comprobados; sin modos setuid/setgid/sticky; los directorios nunca se eliminan). Los directorios de hooks son de confianza como cualquier otra configuración que pertenece a root.

Actualizaciones del sistema base:

- `kpkg update` solo ofrece actualizaciones para las etiquetas de release `vX.Y.Z`; las compilaciones de desarrollo nunca se actualizan.
- El checksum del release está firmado con Ed25519; `kpkg` verifica la firma con las claves de `/etc/kpkg/kyanite-release.pub` (varias claves permiten rotarlas) y después el SHA256 del archivo, antes de extraer nada. Se rechazan los retrocesos de versión.
- El archivo se descomprime en un directorio de preparación del mismo sistema de archivos, con la misma extracción restringida usada para los paquetes, y cada archivo se vuelve a comprobar contra el manifiesto antes de sustituir su destino.
- Los archivos se reemplazan de forma atómica; el marcador de versión se escribe al final, de modo que una actualización interrumpida continúa en el siguiente `kpkg upgrade`. Los archivos que hayas modificado nunca se sobrescriben (la versión nueva se guarda como `<archivo>.kyanite-new`) y se omiten los archivos que pertenecen a paquetes de `kpkg`.

## Pipelines de construcción e imágenes

Sistema de archivos raíz (`build-rootfs.yml`):

- La firma Ed25519 del checksum solo se genera para las etiquetas de release `vX.Y.Z`. Los archivos de otras compilaciones no están firmados ni son actualizables.

Imágenes arrancables (`build-image.yml`, manual):

- Las imágenes se construyen a partir de la última release publicada del sistema de archivos raíz x86_64, no del commit actual. El workflow comprueba el `.sha256` de ese archivo, pero no verifica la firma Ed25519, y si falta el archivo `.sha256` solo muestra un aviso y continúa.
- El kernel, el initramfs, los módulos y el firmware se instalan con `apk` de Alpine, que verifica los paquetes con las claves de firma de Alpine. Kyanite no fija ni revisa esos paquetes.
- Los archivos de imagen publicados (`.img`, `.vdi`, `.vmdk`, `.iso`) todavía no tienen checksum ni firma propios.

## Limitaciones conocidas

Son carencias conocidas, recogidas en la hoja de ruta del proyecto.

| Limitación | Impacto | Estado |
|---|---|---|
| La consola de las imágenes arrancables inicia un shell de root sin login ni contraseña; `root` es el único usuario | Cualquiera con acceso a la consola (o a la consola de la máquina virtual) tiene control total | Abierta (login y usuarios planeados antes de la 1.0) |
| Secure Boot no está soportado | El gestor de arranque y el kernel no están firmados, así que la cadena de arranque no está protegida contra manipulaciones | Abierta |
| Los discos de las imágenes arrancables no están cifrados | Cualquiera con acceso físico al disco puede leer su contenido | Abierta |
| El instalador puede borrar discos enteros y no se ha probado en hardware real | Posible pérdida de datos | Abierta (pruebas en curso) |
| `kpkg upgrade` no actualiza el kernel, el initramfs, los módulos ni el firmware | Las correcciones de seguridad del kernel requieren una imagen nueva | Abierta |
| Los archivos de imagen publicados no tienen checksum ni firma | No se puede autenticar una imagen descargada | Abierta |
| `build-image.yml` solo verifica el SHA256 del rootfs y solo avisa cuando falta | Un rootfs manipulado podría acabar dentro de una imagen | Abierta |
| `--mirror` acepta URLs `http://` | Los metadatos están firmados, así que un atacante de red no puede falsificar paquetes, pero sí puede ver lo que descargas y retener actualizaciones (un índice obsoleto solo se detecta mediante `Valid-Until` y las comprobaciones de fecha). Es preferible HTTPS | Abierta |
| No se comprueban la caducidad ni la revocación de claves | Una clave del archivo de Debian comprometida o retirada sigue siendo de confianza hasta que se actualice el llavero incluido en el rootfs | Abierta |
| La clave de firma de las actualizaciones base está en un secreto de GitHub Actions | Quien comprometa los workflows o los secretos del repositorio puede firmar un release malicioso | Abierta |
| La primera instalación confía en el rootfs descargado | `/etc/kpkg/kyanite-release.pub` y el llavero de Debian forman parte del rootfs, así que la primera descarga es de confianza mediante HTTPS y los archivos `.sha256`/`.sig` | Por diseño |
| Las actualizaciones base no tienen reversión automática | Son idempotentes y se pueden reanudar, pero un release defectuoso debe corregirse con uno más reciente | Abierta |
| Los hooks solo cubren los paquetes que tienen uno | Otros paquetes que necesitan configuración pueden quedar sin configurar; además, un paquete puede incluir un archivo en la ruta de un hook, como cualquier otro archivo | Abierta |
| No se ejecutan los scripts de mantenedor | No es una vulnerabilidad por sí misma, pero los paquetes pueden quedar sin configurar | Por diseño |
| Se confía en `/etc/kpkg/assume-installed` | Quien pueda escribir el archivo puede hacer que `kpkg` omita dependencias | Por diseño |
| Todavía no se han auditado todos los archivos del rootfs | Pueden quedar problemas desconocidos | Planeada |
| `kpkg upgrade` no actualiza los componentes preinstalados (binarios musl enlazados estáticamente, `libc6`, `kvi`, ...) | Las correcciones de los componentes incluidos requieren un nuevo release firmado del rootfs | Mitigada (actualizaciones base), pero hay que publicar un release |

## Versiones soportadas

Kyanite está en versión pre-1.0. Las correcciones de seguridad se aplican en la rama `main` y se publican en el siguiente release; las versiones anteriores no reciben parches. Las imágenes arrancables no se actualizan en el sitio: una corrección que afecte al kernel o a los archivos de arranque requiere construir una imagen nueva.

## Verificar los releases

Cada archivo de release del sistema de archivos raíz tiene un archivo `.sha256` y una firma Ed25519 de este:

```sh
sha256sum -c kyanite-rootfs-<arch>.tar.xz.sha256

# Verifica la firma con la clave pública de rootfs-overlay/etc/kpkg/kyanite-release.pub
PUBHEX=<clave pública de 64 caracteres hexadecimales>
printf '302a300506032b6570032100%s' "$PUBHEX" | xxd -r -p > release.pub.der
openssl pkeyutl -verify -pubin -inkey release.pub.der -keyform DER -rawin \
  -in kyanite-rootfs-<arch>.tar.xz.sha256 -sigfile kyanite-rootfs-<arch>.tar.xz.sha256.sig
```

El `.sha256` protege contra la corrupción; la firma lo autentica. `kpkg upgrade` realiza ambas comprobaciones automáticamente antes de aplicar una actualización base.

Los archivos de las imágenes arrancables todavía no están firmados (consulta las limitaciones conocidas más arriba).
