# Desarrollo

Cómo está organizado el código de Kyanite y cómo se compila. Los comandos y versiones exactos son los del flujo de GitHub Actions.

## Compilación

Se define en:

```text
.github/workflows/build-rootfs.yml
```

Compila para:

- `aarch64-unknown-linux-musl`
- `x86_64-unknown-linux-musl`
- `armv7-unknown-linux-musleabihf`

A grandes rasgos, el flujo:

1. Calcula la versión con `git describe --tags --always`.
2. Compila el init de Kyanite y `kpkg` con Cargo.
3. Compila Brush y uutils coreutils para musl.
4. Descarga y prueba el llavero de Debian.
5. Monta el rootfs y añade la última release de `uutils-extra`.
6. Añade [KyaniteAuth](https://github.com/StringManolo/KyaniteAuth) (versión fija, con firma y sumas verificadas) y glibc (`tools/`).
7. Aplica `rootfs-overlay/`.
8. Genera las sugerencias para comandos que faltan (`tools/generate-command-hints.sh`).
9. Genera el manifiesto de la base.
10. Crea el archivo comprimido y su SHA256.
11. En las releases, firma la suma.

Se ejecuta al hacer push a `main`, con etiquetas `vX.Y.Z` y manualmente.

## Requisitos

Para compilar en local necesitas:

- Las herramientas de Rust
- Los destinos musl de Rust
- `musl-tools`
- `gcc-aarch64-linux-gnu` para compilar para aarch64
- `gcc-arm-linux-gnueabihf` para compilar para armv7

Comprueba en el flujo si hace falta algo más.

## Archivos superpuestos

El contenido de `rootfs-overlay/` se copia en el rootfs generado: configuración, entorno de la shell, etc.

Si lo modificas, revisa rutas, permisos y cómo afecta al manifiesto y a las actualizaciones.

## Probar cambios

Usa un rootfs desechable.

Si tocas el gestor de paquetes, prueba la instalación, actualización, desinstalación, reparación, configuración y auditoría. Si tocas las actualizaciones de la base, prueba con archivos sin modificar y con archivos modificados por el usuario.

## GitHub Actions

Las acciones se fijan a un commit concreto (`dev/pin-actions.py` ayuda a hacerlo) y Dependabot propone actualizaciones.

## Etiquetas de versión

Las compilaciones usan `git describe --tags --always`. Un commit posterior a una release puede llamarse, por ejemplo, `v0.1.0-3-g1a2b3c4`; si no hay etiquetas, la versión puede ser el hash.

Solo las etiquetas `vX.Y.Z` sirven para actualizaciones automáticas.

## Más información

- [Arquitectura](architecture.md)
- [Gestor de paquetes](kpkg.md)
- [Hooks de paquetes](package-hooks.md)
- [Proceso de publicación](releases.md)
- [Hoja de ruta](roadmap.md)
