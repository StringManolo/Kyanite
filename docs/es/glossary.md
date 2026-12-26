# Glosario

Los términos técnicos de la documentación de Kyanite, en pocas palabras.

| Término | Significado |
| --- | --- |
| **Linux** | Una familia de sistemas operativos libres. Kyanite es un sistema Linux pequeño. |
| **Kernel** | El núcleo del sistema operativo, el que habla con el hardware. El rootfs de Kyanite no trae kernel: usa el del equipo donde se ejecuta (el *anfitrión*). Las imágenes x86_64 sí lo incluyen. |
| **Rootfs (sistema de archivos raíz)** | Todos los archivos que forman un sistema Linux: programas, ajustes y carpetas. Kyanite se distribuye como rootfs. |
| **Terminal** | La ventana donde escribes comandos. |
| **Shell** | El programa que lee tus comandos en la terminal y los ejecuta. Kyanite usa Brush. |
| **Comando** | Una orden que escribes en la shell, como `ls` para listar archivos. |
| **Paquete** | Un programa o biblioteca preparado para instalarse fácilmente. |
| **Gestor de paquetes** | La herramienta que instala, actualiza y desinstala paquetes. En Kyanite es `kpkg`. |
| **Repositorio** | Una colección de paquetes en internet. Kyanite usa los de Debian. |
| **Debian** | Una distribución Linux muy conocida, con un catálogo enorme de paquetes. |
| **Init** | El primer programa que arranca el sistema. Abre la shell y mantiene todo en marcha. |
| **PRoot** | Una herramienta que ejecuta un Linux dentro de una carpeta, sin permisos especiales. Kyanite puede usarse así en Android, Linux y Termux. |
| **Rust** | Un lenguaje de programación diseñado para evitar muchos errores de memoria, una causa habitual de fallos de seguridad. |
| **musl y glibc** | Dos bibliotecas de C que los programas necesitan para funcionar. Las herramientas de Kyanite usan musl y los paquetes de Debian, glibc. Kyanite incluye las dos. |
| **Arquitectura** | El tipo de procesador. `aarch64` (ARM64) es habitual en móviles y `x86_64` (AMD64), en PC. |
| **Suma de comprobación (SHA256)** | Una huella corta de un archivo. Si el archivo cambia, la huella también, y así se detectan descargas dañadas. |
| **Firma (Ed25519)** | Una forma de demostrar que un archivo lo ha publicado su verdadero autor. |
| **APK** | El formato de las aplicaciones de Android. |
| **MOTD** | El «mensaje del día» que aparece al iniciar sesión. |
| **Hook** | Una pequeña regla de Kyanite que configura un paquete tras instalarlo. Consulta [hooks de paquetes](package-hooks.md). |
| **Base** | La parte preinstalada de Kyanite, que se actualiza con cada versión de Kyanite y no como los demás paquetes. |

Volver al [índice de documentación](../../README.es.md#documentación).
