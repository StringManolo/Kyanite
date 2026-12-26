# Hooks de paquetes

Para configurar los paquetes, Kyanite usa hooks declarativos en lugar de ejecutar los scripts de Debian.

Un hook describe un conjunto limitado de operaciones que `kpkg` puede hacer dentro del sistema. También puede añadir o ignorar dependencias.

## Dónde están

Los hooks del sistema:

```text
/usr/share/kpkg/hooks/<paquete>.hook
```

Los hooks locales, que tienen prioridad:

```text
/etc/kpkg/hooks.d/
```

Las dependencias que se ignoran en todos los paquetes:

```text
/etc/kpkg/ignore-depends
```

Un hook local sustituye por completo al del sistema para ese paquete. Los paquetes no pueden escribir en ninguna de las dos carpetas.

## Formato

Primero van las líneas de dependencias y después una sección por etapa, con una acción por línea. Las líneas que empiezan por `#` son comentarios.

```text
depends ncurses-term
ignore-depends debconf

[post-install]
symlink vim.basic usr/bin/vim

[post-remove]
symlink kvi-wrapper usr/bin/vim
```

Las etapas son `pre-install`, `post-install`, `pre-remove` y `post-remove`.

## Acciones disponibles

El conjunto de acciones es cerrado:

| Acción | Argumentos |
| --- | --- |
| `mkdir` | `RUTA [MODO]` |
| `symlink` | `DESTINO RUTA` (crea o reemplaza) |
| `link-default` | `DESTINO RUTA` (solo si `RUTA` no existe) |
| `copy-default` | `ORIGEN RUTA` (solo si `RUTA` no existe) |
| `remove` | `RUTA` (nunca una carpeta) |
| `chmod` | `MODO RUTA` (sin bits setuid, setgid ni sticky) |
| `builtin` | `update-ca-certificates` |

Las rutas son relativas a la raíz del sistema. Un hook no es un script de shell: no puede ejecutar nada más.

### Variables

Los argumentos pueden usar variables, que `kpkg` sustituye según `--arch`:

| Variable | Valor |
| --- | --- |
| `${triplet}` | Triplete de Debian: `aarch64-linux-gnu` (arm64), `x86_64-linux-gnu` (amd64), `arm-linux-gnueabihf` (armhf) |

Una variable desconocida, o una arquitectura sin triplete, hace que la acción falle. Así, un mismo hook sirve para todas:

```text
[post-install]
mkdir lib/${triplet}
symlink /usr/lib/libc.so.6 lib/${triplet}/libc.so.6
```

## Ejemplo: certificados

Para el paquete `ca-certificates`, Kyanite genera con código propio este archivo:

```text
/etc/ssl/certs/ca-certificates.crt
```

El hook de `curl` añade `ca-certificates` como dependencia, para que los certificados estén disponibles al instalarlo.

## Compilar con gcc

`gcc` solo *recomienda* `libc6-dev`, así que su hook lo añade como dependencia. El hook de `libc6-dev` enlaza `/lib/<triplete>/libc.so.6` con la glibc de la base en `/usr/lib`, porque el script de enlazado `libc.so` de `libc6-dev` apunta a esa ruta.

## Recuperar los comandos de la base

Algunos paquetes de Debian (`findutils`, `grep`, `sed`, `procps`, `tar`, `util-linux`, `xxd`) sustituyen comandos que Kyanite ofrece mediante `uutils-extra`. Al desinstalarlos, sus hooks `post-remove` restauran los enlaces.

## Editores

El hook de `vim` hace que `vi`, `vim`, `ex` y `view` abran el Vim de Debian tras instalarlo, y que vuelvan a abrir `kvi` al desinstalarlo.

## Volver a ejecutar los hooks

Para todos los paquetes instalados:

```sh
kpkg configure
```

Para algunos:

```sh
kpkg configure curl ca-certificates
```

## Escribir un hook

Mira primero qué hacen los scripts de Debian del paquete, decide qué parte necesita Kyanite y exprésala con las acciones disponibles o con un `builtin` existente.

Para probarlo:

1. Instala el paquete en un rootfs limpio.
2. Comprueba los archivos y la configuración.
3. Ejecuta `kpkg configure` otra vez.
4. Desinstálalo y comprueba que queda limpio.
5. Prueba las dependencias que añada el hook.

Tienes ejemplos reales en [`rootfs-overlay/usr/share/kpkg/hooks/`](../../rootfs-overlay/usr/share/kpkg/hooks/).
