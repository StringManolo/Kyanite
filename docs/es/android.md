# Kyanite en Android

Un resumen sencillo de la aplicación de Kyanite para Android. Para los detalles completos y actualizados, consulta el [repositorio de KyaniteAndroid](https://github.com/StringManolo/KyaniteAndroid).

## ¿Qué es?

Una aplicación de Android que ejecuta Kyanite con su propia terminal. Usa PRoot, así que no necesita permisos especiales. El sistema Kyanite viene dentro de la aplicación.

## Instalación

1. Descarga la última APK: [64 bits](https://github.com/StringManolo/KyaniteAndroid/releases/latest/download/Kyanite.apk) (la mayoría de los móviles) o [32 bits](https://github.com/StringManolo/KyaniteAndroid/releases/latest/download/kyanite_v7.apk) (móviles antiguos).
2. Abre el archivo e instálalo. Puede que Android te pida permiso para instalar desde ese origen.
3. Las actualizaciones siempre piden tu confirmación y deben estar firmadas con la misma clave que la versión instalada.

## Primer arranque

En una instalación nueva, Kyanite se instala y arranca solo en modo **Sistema + Normal**. Puedes cambiarlo cuando quieras con el botón ⚙.

Kyanite tiene usuarios, grupos y `sudo` como cualquier Linux, y un asistente te ayuda a crear tu usuario. Bajo PRoot, los usuarios no sirven como barrera de seguridad.

## Formas de usar Kyanite

| Modo | Qué ocurre |
| --- | --- |
| **Normal** | Los cambios se conservan entre sesiones. |
| **Efímero** | Todo se borra al salir. Usa almacenamiento temporal en disco, así que pueden quedar restos en la memoria flash. |
| **VM** | Experimental. Se ejecuta en una máquina emulada (QEMU): mucho más lento, pero no escribe nada en disco. No está en la versión de 32 bits. |

También puedes elegir entre **Sistema** (tu Kyanite instalado) y **LiveCD** (el sistema que trae la aplicación, como un live CD).

## Ventana y teclado

- **Pantalla completa** o **ventana flotante** (requiere el permiso «Mostrar sobre otras aplicaciones»). La ventana flotante se puede mover, redimensionar, girar, fijar, hacer transparente y minimizar.
- Una **barra de teclas extra** añade ESC, TAB, CTRL, ALT, las flechas y más. Toca un modificador para usarlo una vez, o mantenlo pulsado para bloquearlo.
- En los ajustes puedes elegir los colores y el tamaño de letra. Pellizca para ampliar el texto.

## Privacidad y seguridad

- Bloqueo con PIN.
- Cifrado de los sistemas guardados.
- Opciones para impedir capturas de pantalla, ocultar notificaciones y vaciar el portapapeles.
- Un interruptor para cortar el acceso de la aplicación a la red.
- Borrado programado de los datos.

## Firewall

La aplicación incluye un firewall basado en una versión modificada de PRoot. Viene desactivado y no funciona en modo VM.

- Controla qué programas pueden conectarse a internet y, si quieres, inspecciona y modifica su tráfico web.
- Puertos públicos delante de los servidores que ejecutes dentro de un entorno ([guía](https://github.com/StringManolo/KyaniteAndroid/blob/main/docs/INCOMING.md)).
- El comando `kyanite-firewall` para gestionar las reglas desde scripts.

Las novedades de cada versión están en las [releases](https://github.com/StringManolo/KyaniteAndroid/releases).

## Escritorio

La aplicación incluye un escritorio gráfico (Openbox, paneles, tienda de aplicaciones, gestor de archivos y sonido) sin necesidad de Termux:X11. Actívalo en Ajustes > Escritorio. La primera vez instala algunos programas, así que necesita conexión a internet y puede tardar unos minutos. No tiene aceleración por GPU.

## Conviene saber

- PRoot **no** es una barrera de seguridad. Si necesitas más aislamiento, usa el modo VM.
- Android 12 y posteriores pueden cerrar procesos en segundo plano. Si tus sesiones se cierran solas, busca el ajuste relacionado con el «phantom process killer».
- Una vez dentro, instala programas con `apt`, `apk` o `kpkg`. Consulta la [guía de kpkg](kpkg.md).
