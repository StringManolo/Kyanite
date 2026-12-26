# Uso

Cómo es la shell de Kyanite y cómo personalizarla.

## Iniciar una sesión

`/bin/sh` apunta a `/sbin/init`. Init prepara la terminal y, si KyaniteAuth está presente, empieza por `login`. Después se abre Brush como shell interactiva de inicio de sesión.

Al salir de la shell, init termina y se cierra la sesión.

## Archivos de configuración

| Ruta | Para qué sirve |
| --- | --- |
| `/etc/profile` | Perfil de inicio de sesión; muestra el MOTD y carga `~/.bashrc` |
| `/root/.bashrc` | Prompt, historial, alias y funciones |
| `/etc/update-motd.d/` | Scripts que generan el mensaje del día |
| `/etc/motd` | Texto fijo opcional que se muestra después |
| `/etc/kyanite/logo/` | Logotipos que muestra el script del MOTD |
| `/etc/os-release` | Nombre de la distribución y versión |

Los usuarios nuevos reciben una copia de la configuración predeterminada desde `/etc/skel`.

Los archivos originales están en [`rootfs-overlay/`](../../rootfs-overlay/).

## Personalizar el mensaje del día

Los scripts de `/etc/update-motd.d/` se ejecutan por orden de nombre: el logotipo (`00-logo`), un resumen del sistema (`10-info`) y unos consejos rápidos (`90-hints`).

Para desactivar uno sin borrarlo:

```sh
chmod -x /etc/update-motd.d/00-logo
```

Para añadir un mensaje fijo:

```sh
printf '%s\n' 'Te damos la bienvenida a Kyanite' > /etc/motd
```

Para que no se te muestre al iniciar sesión:

```sh
touch ~/.hushlogin
```

Los colores se desactivan si existe `NO_COLOR` o si `TERM` es `dumb`.

Estos scripts se ejecutan con `/bin/brush`, así que no necesitan la línea `#!/bin/sh`.

## Cambiar el logotipo

Los logotipos son archivos ya coloreados llamados `/etc/kyanite/logo/banner-<ancho>.<truecolor|256>.ans`. El script elige el más grande que quepa en la terminal, hasta `KYANITE_BANNER_MAX` (24 por defecto). En terminales sin 256 colores no se muestra. Para usar el tuyo, sustituye esos archivos o edita `/etc/update-motd.d/00-logo`.

## Prompt e historial

El prompt muestra el usuario, el equipo, la carpeta, la rama de Git si estás en un repositorio y el código de salida del último comando fallido. El historial es prácticamente ilimitado y se guarda tras cada comando.

## Alias y comandos de ayuda

| Comando | Qué hace |
| --- | --- |
| `apk`, `pkg`, `kp`, `kpk` | Lo mismo que `kpkg` |
| `apt`, `apt-get` | `kpkg` con la sintaxis de `apt` |
| `update` | `kpkg update && kpkg upgrade` |
| `ll`, `la`, `..`, `...` | Atajos para listar y cambiar de carpeta |
| `c`, `cl`, `clear` | Limpian la pantalla (`cl` además lista los archivos) |
| `q`, `quit` | Salir |
| `mkcd CARPETA` | Crea una carpeta y entra en ella |
| `extract ARCHIVO...` | Descomprime la mayoría de los formatos |
| `gacp "mensaje"` | Git add, commit y push |

La lista completa está en `/root/.bashrc`.

## Editores

[`kvi`](https://github.com/StringManolo/uutils-extra/blob/main/KVI.md) es lo que se abre con `v`, `vi` y `vim`. Si instalas el `vim` de Debian (`apt install vim`), pasa a usarse Vim, y al desinstalarlo vuelve `kvi`.

`kvi` puede completar texto con IA. Consulta [qué se envía y adónde](../../SECURITY.md#ai-completion-in-kvi) (en inglés).

## Comandos que faltan

Si escribes un comando conocido que no está instalado, la shell te dice qué paquete lo trae, por ejemplo `kpkg add ncurses-bin`. Algunas funciones de ayuda necesitan instalar antes:

```sh
apt install git curl unzip
```

Para instalar y gestionar paquetes, consulta la [guía de kpkg](kpkg.md).

## Entorno

El lanzador suele definir variables como `HOME`, `USER`, `LOGNAME`, `TERM`, `LANG` y `PATH`. Sus valores pueden variar según la terminal y el sistema anfitrión.
