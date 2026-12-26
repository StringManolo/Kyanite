# Versiones

Kyanite publica en GitHub Releases un rootfs para cada arquitectura.

## Etiquetas

Las releases usan el formato `vX.Y.Z`:

```sh
git tag -a v0.1.0 -m "Kyanite 0.1.0"
git push origin v0.1.0
```

Al subir una etiqueta así se lanza el flujo de publicación. Las actualizaciones automáticas ignoran cualquier otro formato.

## Archivos de cada release

Para cada arquitectura:

- `kyanite-rootfs-<arch>.tar.xz`
- `kyanite-rootfs-<arch>.tar.xz.sha256`
- `kyanite-rootfs-<arch>.tar.xz.sha256.sig`

El `.sig` es una firma Ed25519 del archivo `.sha256`.

## Clave de firma

La clave pública está en:

```text
rootfs-overlay/etc/kpkg/kyanite-release.pub
```

La privada se guarda como secreto del repositorio de GitHub:

```text
KYANITE_SIGNING_KEY
```

Nunca la subas ni la publiques.

Para verificar una descarga, consulta [verificación de releases](../../SECURITY.es.md#verificar-las-releases).

## Changelog

Si una versión necesita algo más que actualizar archivos (por ejemplo, reemplazar un paquete preinstalado), añade una sección para ella en:

```text
rootfs-overlay/usr/kyanite/CHANGELOG
```

Allí se describen las operaciones que el actualizador puede hacer en esas transiciones.

## Compilaciones de desarrollo

Las compilaciones de commits sin etiqueta se nombran con `git describe`:

```text
v0.1.0-3-g1a2b3c4
```

No sirven para actualizaciones automáticas, que solo consideran las etiquetas `vX.Y.Z`.

## Imágenes x86_64

Las compila el flujo manual `build-image.yml` a partir del último rootfs x86_64 publicado. Están en la [release `qemuTest`](https://github.com/StringManolo/Kyanite/releases/tag/qemuTest); el script `dev/realease-virt-and-hw-images-on-tag.sh` lanza esa compilación.

## Aplicación de Android

Tiene su propio repositorio y sus propias releases:

- [Releases de KyaniteAndroid](https://github.com/StringManolo/KyaniteAndroid/releases)
- [Descargar la última APK](https://github.com/StringManolo/KyaniteAndroid/releases/latest/download/Kyanite.apk)
