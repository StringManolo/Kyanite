🇪🇸 Español | [🇺🇸 English](README.md) | [🇷🇺 Русский](README.ru.md) | [🇨🇳 简体中文](README.zh-CN.md)

# Kyanite

Kyanite es un sistema Linux ligero escrito en Rust, desde el sistema de inicio y la shell hasta el gestor de paquetes, las cuentas de usuario y los comandos del día a día. Rust ayuda a prevenir muchos de los errores de memoria más habituales. [Funciona casi en cualquier sitio](#obtener-kyanite), desde el móvil hasta un PC o el navegador. Con `apt` o `apk` puedes instalar cualquier programa de los repositorios de Debian.

![Kyanite login screen](docs/screenshot.png)
[![Build Kyanite Rootfs](https://github.com/StringManolo/Kyanite/actions/workflows/build-rootfs.yml/badge.svg)](https://github.com/StringManolo/Kyanite/actions/workflows/build-rootfs.yml)

## ¿Por qué Kyanite?

- **Rootfs diminuto:** apenas 11 MB de descarga, con glibc incluida para los paquetes de Debian. Ideal para móviles antiguos, entornos sin root y contenedores ligeros en la nube.
- **Más seguro desde el diseño:** con memoria segura, verificado y [auditado](SECURITY.es.md#auditoría-de-seguridad).
- **Multiusuario:** usuarios, grupos y `sudo`, como en cualquier Linux.
- **Escritorio gráfico:** un escritorio ligero que ya viene en la aplicación de Android (en desarrollo).
- **Familiar:** si sabes usar Linux, ya sabes usar Kyanite.
- **Más que una distro al uso:** además de arrancar como cualquier otro Linux, funciona sin root, ya sea como aplicación de Android o con un usuario sin privilegios en otro sistema Linux.

¿Acabas de llegar a Linux? El [glosario](docs/es/glossary.md) explica los términos técnicos que aparecen aquí.

## Obtener Kyanite

### En el navegador

Una demo muy limitada, con un kernel Linux real funcionando en tu navegador. No hay que instalar nada, pero es solo una pequeña muestra del sistema completo.

[**Prueba Kyanite en el navegador**](https://unkernel-kyanite.netlify.app) · [Documentación](docs/es/unkernel-kyanite.md)

### En Android (recomendado, sin root)

1. Descarga Kyanite para Android (.apk):
   - [**64 bits** (la mayoría de los móviles)](https://github.com/StringManolo/KyaniteAndroid/releases/latest/download/Kyanite.apk)
   - [32 bits (móviles antiguos)](https://github.com/StringManolo/KyaniteAndroid/releases/latest/download/kyanite_v7.apk)
2. Abre el archivo descargado e instálalo (puede que Android te pida permiso para instalar aplicaciones de este origen).
3. Abre la aplicación y, en la primera pantalla, elige cómo quieres arrancar Kyanite.

¿No sabes cuál necesitas? La [web de Kyanite](https://stringmanolo.github.io/KyaniteAndroid/en/) te lo dice. También tienes la [guía de Android](docs/es/android.md) y el [código fuente](https://github.com/StringManolo/KyaniteAndroid).

### En un PC o máquina virtual

Descarga las [imágenes de disco x86_64](https://github.com/StringManolo/Kyanite/releases/tag/qemuTest) para usarlas en VirtualBox, VMware o QEMU, o para arrancar un PC desde un USB. También hay un live CD con instalador. Consulta la [guía de instalación](docs/es/installation.md#pc-o-máquina-virtual).

### En Linux (sin root)

Descarga el rootfs para `x86_64`, `aarch64` o `armv7` desde la [página de Releases](https://github.com/StringManolo/Kyanite/releases) y sigue la [guía de Linux](docs/es/installation.md#linux) para usarlo con PRoot. Las versiones publicadas van firmadas, y también puedes usar [Docker](docs/es/installation.md#docker). Si prefieres arrancar el sistema completo o usar una máquina virtual, descarga las [imágenes de disco](#en-un-pc-o-máquina-virtual).

### En Termux

Instala Kyanite con un solo script, o úsalo con proot-distro o QEMU. Consulta la [guía de Termux](docs/es/installation.md#termux).

## Primeros pasos

Con Kyanite ya en marcha, prueba algunos comandos básicos:

```sh
pwd        # muestra en qué carpeta estás
ls         # lista los archivos de la carpeta
cd /etc    # cambia de carpeta
```

Para instalar programas, usa la sintaxis que ya conozcas:

```sh
apt update && apt install curl
# o
apk update && apk add curl
```

Tienes más ejemplos en la [guía de uso](docs/es/usage.md) y en la [guía de kpkg](docs/es/kpkg.md).

## ¿Qué incluye?

| Componente | Para qué sirve |
| --- | --- |
| Kernel Linux | Incluido en las imágenes de disco (el de Alpine); el rootfs usa el de tu sistema |
| `kyanite-init` | Arranca el sistema y abre la shell |
| [Brush](https://github.com/reubeno/brush) | La shell: el programa donde escribes los comandos |
| [uutils coreutils](https://github.com/uutils/coreutils) | Comandos del día a día, como `ls` y `cp`, escritos en Rust |
| [uutils-extra](https://github.com/StringManolo/uutils-extra) | Más comandos escritos en Rust, como `find`, `grep`, `sed`, `ps`, `tar`, `file` y `free` |
| [KyaniteAuth](https://github.com/StringManolo/KyaniteAuth) | Usuarios y cuentas: `login`, `su`, `sudo`, `visudo` y `passwd` |
| Asistente de primer arranque | Te ayuda a crear tu primer usuario |
| `kpkg` | El gestor de paquetes: instala y desinstala programas de Debian |
| Runtime de glibc | Permite ejecutar los programas de Debian |
| [kvi](https://github.com/StringManolo/uutils-extra/blob/main/KVI.md) | Un editor de texto ligero que se abre con `vi` o `vim` mientras no instales Vim |

¿Quieres saber cómo encajan las piezas? Lee la [guía de arquitectura](docs/es/architecture.md).

## Escritorio (en desarrollo)

[Kyanite Desktop](https://github.com/StringManolo/KyaniteDesktop) es un escritorio gráfico basado en Openbox, con un panel y un gestor de fondos de pantalla escritos en Rust. Ya viene en [KyaniteAndroid](https://github.com/StringManolo/KyaniteAndroid) y más adelante llegará al propio Kyanite.

![Kyanite Desktop](docs/desktop.jpg)

También están en desarrollo:

- [Kyanite Browser](https://github.com/StringManolo/Kyanite-Browser): un navegador web escrito en Rust (alpha).
- [Kyanite Chat](https://github.com/StringManolo/KyaniteChat): chat cifrado entre pares desde el navegador (beta).

## Documentación

| Guía | Contenido |
| --- | --- |
| [Glosario](docs/es/glossary.md) | Los términos técnicos, explicados con palabras sencillas |
| [Guía de Android](docs/es/android.md) | Cómo usar Kyanite en el móvil |
| [Instalación](docs/es/installation.md) | Instalación paso a paso en Android, PC, máquinas virtuales, Linux, Termux y Docker |
| [Imágenes x86_64](docs/es/x86_64-images.md) | Imágenes de disco para PC y máquinas virtuales (QEMU, VirtualBox, VMware) |
| [Usuarios y cuentas](docs/es/users.md) | Primer arranque, `sudo` y opciones de inicio de sesión |
| [Uso](docs/es/usage.md) | El entorno de la shell y cómo personalizarlo |
| [Gestor de paquetes (`kpkg`)](docs/es/kpkg.md) | Comandos, opciones y gestión de paquetes |
| [Hooks de paquetes](docs/es/package-hooks.md) | Cómo configura Kyanite los paquetes |
| [Arquitectura](docs/es/architecture.md) | Componentes y diseño del sistema |
| [Demo del navegador](docs/es/unkernel-kyanite.md) | Cómo funciona y qué limitaciones tiene |
| [Desarrollo](docs/es/development.md) | Cómo compilar y trabajar con el código |
| [Versiones](docs/es/releases.md) | Numeración de versiones y proceso de publicación |
| [Limitaciones conocidas](docs/es/limitations.md) | Notas de compatibilidad y limitaciones técnicas actuales |
| [Hoja de ruta](docs/es/roadmap.md) | Ideas en estudio y posibles mejoras |

## Seguridad

[SECURITY.es.md](SECURITY.es.md) explica el modelo de amenazas, las protecciones actuales, las carencias conocidas y cómo informar de una vulnerabilidad.

## Contribuir

¿Algún paquete no funciona? [Abre una incidencia](https://github.com/StringManolo/Kyanite/issues) y se parcheará. Si quieres compilar Kyanite, consulta la [guía de desarrollo](docs/es/development.md).
