🇺🇸 English | [🇪🇸 Español](README.es.md) | [🇷🇺 Русский](README.ru.md) | [🇨🇳 简体中文](README.zh-CN.md)

# Kyanite

Kyanite es un pequeño sistema Linux, fácil de transportar y de usar. Sus herramientas principales están escritas en Rust, un lenguaje de programación que ayuda a evitar muchos errores habituales de memoria. Puedes instalar miles de programas adicionales desde Debian con un solo comando.

![Pantalla de inicio de sesión de Kyanite](docs/es/screenshot.png)
[![Compilación de Kyanite Rootfs](https://github.com/StringManolo/Kyanite/actions/workflows/build-rootfs.yml/badge.svg)](https://github.com/StringManolo/Kyanite/actions/workflows/build-rootfs.yml)

## En pocas palabras

- **Pequeño:** un sistema base compacto, rápido de descargar e iniciar.
- **Más seguro desde el diseño:** el sistema de inicio, el gestor de paquetes, la shell y los comandos básicos están escritos en Rust.
- **Mucho software:** `kpkg` instala programas desde los repositorios de Debian.
- **Familiar:** comandos habituales y una shell interactiva, listos para usar.
- **Puede ejecutarse como una aplicación:** no sustituye a tu sistema operativo. En Android es una aplicación normal; en Linux se ejecuta dentro de una carpeta.

¿Es tu primer contacto con Linux? El [glosario](docs/es/glossary.md) explica los términos técnicos utilizados aquí.

## Obtener Kyanite

### En el navegador

Una demo especial de Kyanite que se ejecuta directamente en tu navegador web.

[**Prueba Kyanite en tu navegador**](https://unkernel-kyanite.netlify.app) · [Documentación](docs/es/unkernel-kyanite.md)

### En Android (la opción más sencilla)

1. Descarga Kyanite para Android (.apk):
   - [**64 bits** (la mayoría de los teléfonos)](https://github.com/StringManolo/KyaniteAndroid/releases/latest/download/Kyanite.apk)
   - [32 bits (teléfonos antiguos)](https://github.com/StringManolo/KyaniteAndroid/releases/latest/download/kyanite_v7.apk)
2. Abre el archivo descargado e instálalo (Android puede pedirte permiso para instalar aplicaciones desde esta fuente).
3. Abre la aplicación y elige cómo iniciar Kyanite en la primera pantalla.

¿No sabes cuál descargar? La [web de Kyanite](https://stringmanolo.github.io/KyaniteAndroid/en/) te recomienda la versión adecuada. Si una no se instala, prueba la otra. Encontrarás más detalles en la [guía de Android](docs/es/android.md). Código fuente: [KyaniteAndroid](https://github.com/StringManolo/KyaniteAndroid).

### En Windows

Ejecuta Kyanite en VirtualBox, VMware o QEMU, o inicia un PC real desde una memoria USB con Rufus. Consulta la [guía de Windows](docs/es/installation.md#windows).

### En Linux

Descarga un archivo del sistema de archivos raíz desde la [página de versiones](https://github.com/StringManolo/Kyanite/releases). Hay tres arquitecturas disponibles:

- `aarch64` (ARM64)
- `x86_64` (AMD64)
- `armv7` (ARM de 32 bits)

Cada versión incluye el archivo, su suma de comprobación SHA256 y una firma, para que puedas comprobar que la descarga es auténtica. Sigue paso a paso la [guía de Linux](docs/es/installation.md#linux). También puedes utilizar [Docker](docs/es/installation.md#docker).

### En Termux

Ejecuta Kyanite en tu teléfono desde Termux, con proot-distro o QEMU. Consulta la [guía de Termux](docs/es/installation.md#termux).

## Primeros pasos

Una vez que Kyanite esté en marcha, puedes probar algunos comandos básicos:

```sh
pwd        # muestra la carpeta en la que estás
ls         # muestra los archivos de esta carpeta
cd /etc    # cambia a otra carpeta
```

Para instalar software, utiliza `kpkg`:

```sh
kpkg update
kpkg add curl
```

La [guía de uso](docs/es/usage.md) y la [guía de kpkg](docs/es/kpkg.md) contienen más ejemplos.

## ¿Qué incluye?

| Componente | Función |
| --- | --- |
| `kyanite-init` | Inicia el sistema y abre la shell |
| [Brush](https://github.com/reubeno/brush) | La shell: el programa en el que escribes comandos |
| [uutils coreutils](https://github.com/uutils/coreutils) | Comandos cotidianos como `ls` y `cp`, escritos en Rust |
| `kpkg` | El gestor de paquetes: instala y elimina programas de Debian |
| Entorno de ejecución de glibc | Permite ejecutar programas de Debian |
| [kvi](https://github.com/StringManolo/uutils-extra/blob/main/KVI.md) | Editor de texto ligero, al estilo de Vim |

¿Quieres saber cómo encajan todas las piezas? Lee la [guía de arquitectura](docs/es/architecture.md).

## Documentación

| Guía | Contenido |
| --- | --- |
| [Glosario](docs/es/glossary.md) | Explicación de términos técnicos en lenguaje sencillo |
| [Guía de Android](docs/es/android.md) | Cómo usar Kyanite en tu teléfono |
| [Instalación](docs/es/installation.md) | Instalación paso a paso en Android, Windows, Linux, Termux y Docker |
| [Imágenes x86_64](docs/es/x86_64-images.md) | Imágenes de disco para PC y máquinas virtuales (QEMU, VirtualBox, VMware) |
| [Uso](docs/es/usage.md) | Entorno de shell y personalización |
| [Gestor de paquetes (`kpkg`)](docs/es/kpkg.md) | Comandos, opciones y gestión de paquetes |
| [Hooks de paquetes](docs/es/package-hooks.md) | Cómo configura Kyanite los paquetes |
| [Arquitectura](docs/es/architecture.md) | Componentes y diseño del sistema |
| [UnkernelKyanite](docs/es/unkernel-kyanite.md) | Ejecutar Kyanite en un navegador: arquitectura, red Wisp, cuotas de Cloudflare y limitaciones del navegador |
| [Desarrollo](docs/es/development.md) | Cómo compilar y trabajar con el código fuente |
| [Versiones](docs/es/releases.md) | Versionado y proceso de publicación |
| [Limitaciones conocidas](docs/es/limitations.md) | Notas actuales de compatibilidad y limitaciones técnicas |
| [Hoja de ruta](docs/es/roadmap.md) | Áreas en exploración y posibles mejoras futuras |

## Seguridad

La seguridad es un objetivo importante del diseño. [SECURITY.md](SECURITY.md) describe el modelo de amenazas, las protecciones existentes, las carencias conocidas y cómo informar de una vulnerabilidad. Traducciones: [Español](SECURITY.es.md), [Русский](SECURITY.ru.md), [简体中文](SECURITY.zh-CN.md).

## Colaborar

Kyanite se desarrolla de forma abierta. La [guía de desarrollo](docs/es/development.md) explica cómo compilarlo y por dónde empezar.
