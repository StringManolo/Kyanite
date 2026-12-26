# Релизы

Kyanite публикует в GitHub Releases rootfs для каждой поддерживаемой архитектуры.

## Теги версий

Релизы помечаются тегами вида `vX.Y.Z`:

```sh
git tag -a v0.1.0 -m "Kyanite 0.1.0"
git push origin v0.1.0
```

Отправка такого тега запускает выпуск релиза. Другие форматы для автообновления не используются.

## Файлы релиза

Для каждой архитектуры:

- `kyanite-rootfs-<arch>.tar.xz`
- `kyanite-rootfs-<arch>.tar.xz.sha256`
- `kyanite-rootfs-<arch>.tar.xz.sha256.sig`

`.sig` — это подпись Ed25519 файла `.sha256`.

## Ключ подписи

Открытый ключ:

```text
rootfs-overlay/etc/kpkg/kyanite-release.pub
```

Закрытый хранится в секрете репозитория GitHub:

```text
KYANITE_SIGNING_KEY
```

Никогда не коммитьте и не публикуйте его.

Как проверить загрузку: [проверка релизов](../../SECURITY.ru.md#проверка-релизов).

## Changelog

Если выпуск требует большего, чем замена файлов (например, замены предустановленного пакета), добавьте раздел для новой версии в:

```text
rootfs-overlay/usr/kyanite/CHANGELOG
```

Там описываются действия, которые программа обновления может выполнить при таком переходе.

## Сборки для разработки

Коммиты без тега релиза обозначаются через `git describe`:

```text
v0.1.0-3-g1a2b3c4
```

Они не участвуют в автообновлении: учитываются только теги `vX.Y.Z`.

## Образы x86_64

Их собирает вручную запускаемый сценарий `build-image.yml` из последнего опубликованного rootfs x86_64. Они лежат в [релизе `qemuTest`](https://github.com/StringManolo/Kyanite/releases/tag/qemuTest); сборку запускает `dev/realease-virt-and-hw-images-on-tag.sh`.

## Приложение для Android

У него свой репозиторий и свои релизы:

- [Релизы KyaniteAndroid](https://github.com/StringManolo/KyaniteAndroid/releases)
- [Скачать последний APK](https://github.com/StringManolo/KyaniteAndroid/releases/latest/download/Kyanite.apk)
