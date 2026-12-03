🇷🇺 Русский | [🇺🇸 English](README.md) | [🇪🇸 Español](README.es.md) | [🇨🇳 简体中文](README.zh-CN.md)

# Kyanite

Kyanite — это небольшая Linux-система, которую легко носить с собой и легко использовать. Её основные инструменты написаны на Rust — языке программирования, который помогает избежать многих распространённых ошибок работы с памятью. Одной командой вы можете установить тысячи дополнительных программ из Debian.

![Экран входа Kyanite](docs/screenshot.png)

[![Build Kyanite Rootfs](https://github.com/StringManolo/Kyanite/actions/workflows/build-rootfs.yml/badge.svg)](https://github.com/StringManolo/Kyanite/actions/workflows/build-rootfs.yml)

## Коротко

- **Небольшая:** компактная базовая система, которую быстро скачать и запустить.
- **Безопаснее по замыслу:** система инициализации, менеджер пакетов, оболочка и основные команды написаны на Rust.
- **Много программ:** `kpkg` устанавливает программы из репозиториев Debian.
- **Привычная:** обычные команды и интерактивная оболочка — всё готово к работе.
- **Работает как приложение:** она не заменяет вашу операционную систему. На Android это обычное приложение, на Linux — работает внутри папки.

Впервые видите Linux? [Глоссарий](docs/ru/glossary.md) простым языком объясняет технические слова, которые здесь встречаются.

## Как получить Kyanite

### На Android (проще всего)

1. Скачайте Kyanite для Android (.apk):
   - [**64-битная** (большинство телефонов)](https://github.com/StringManolo/KyaniteAndroid/releases/latest/download/Kyanite.apk)
   - [32-битная (старые телефоны)](https://github.com/StringManolo/KyaniteAndroid/releases/latest/download/kyanite_v7.apk)
2. Откройте скачанный файл и установите его (Android может попросить разрешить установку приложений из этого источника).
3. Откройте приложение и на первом экране выберите, как запускать Kyanite.

Не уверены, какую скачать? [Сайт Kyanite](https://stringmanolo.github.io/KyaniteAndroid/ru/) подскажет подходящую, а если одна не устанавливается, попробуйте другую. Подробности — в [руководстве по Android](docs/ru/android.md). Исходный код: [KyaniteAndroid](https://github.com/StringManolo/KyaniteAndroid).

### На Windows

Запустите Kyanite в VirtualBox, VMware или QEMU либо загрузите настоящий компьютер с USB-накопителя через Rufus. См. [руководство для Windows](docs/ru/installation.md#windows).

### На Linux

Скачайте архив корневой файловой системы на [странице Releases](https://github.com/StringManolo/Kyanite/releases). Доступны три архитектуры:

- `aarch64` (ARM64)
- `x86_64` (AMD64)
- `armv7` (32-битный ARM)

Каждый релиз включает архив, его контрольную сумму SHA256 и подпись, чтобы вы могли убедиться в подлинности загрузки. Следуйте [руководству для Linux](docs/ru/installation.md#linux) шаг за шагом. Можно также использовать [Docker](docs/ru/installation.md#docker).

### В Termux

Запустите Kyanite на телефоне из Termux через proot-distro или QEMU. См. [руководство для Termux](docs/ru/installation.md#termux).

## Первые шаги

Когда Kyanite запущена, попробуйте несколько простых команд:

```sh
pwd        # показать папку, в которой вы находитесь
ls         # показать файлы в этой папке
cd /etc    # перейти в другую папку
```

Чтобы установить программу, используйте `kpkg`:

```sh
kpkg update
kpkg add curl
```

Больше примеров — в [руководстве по использованию](docs/ru/usage.md) и [документации по kpkg](docs/ru/kpkg.md).

## Что входит в состав?

| Компонент | Что делает |
| --- | --- |
| `kyanite-init` | Запускает систему и открывает оболочку |
| [Brush](https://github.com/reubeno/brush) | Оболочка: программа, в которой вы вводите команды |
| [uutils coreutils](https://github.com/uutils/coreutils) | Повседневные команды, такие как `ls` и `cp`, написанные на Rust |
| `kpkg` | Менеджер пакетов: устанавливает и удаляет программы из Debian |
| Среда выполнения glibc | Позволяет запускать программы из Debian |
| [kvi](https://github.com/StringManolo/uutils-extra/blob/main/KVI.md) | Лёгкий текстовый редактор в стиле Vim |

Хотите узнать, как всё это устроено? Прочитайте [описание архитектуры](docs/ru/architecture.md).

## Документация

| Руководство | О чём |
| --- | --- |
| [Глоссарий](docs/ru/glossary.md) | Технические слова простым языком |
| [Руководство по Android](docs/ru/android.md) | Использование Kyanite на телефоне |
| [Установка](docs/ru/installation.md) | Пошаговая установка на Android, Windows, Linux, Termux и Docker |
| [Образы x86_64](docs/ru/x86_64-images.md) | Образы дисков для ПК и виртуальных машин (QEMU, VirtualBox, VMware) |
| [Использование](docs/ru/usage.md) | Окружение оболочки и настройка |
| [Менеджер пакетов (`kpkg`)](docs/ru/kpkg.md) | Команды, параметры и управление пакетами |
| [Хуки пакетов](docs/ru/package-hooks.md) | Как Kyanite настраивает пакеты |
| [Архитектура](docs/ru/architecture.md) | Компоненты и устройство системы |
| [Разработка](docs/ru/development.md) | Сборка и работа с исходным кодом |
| [Релизы](docs/ru/releases.md) | Версионирование и процесс выпуска |
| [Известные ограничения](docs/ru/limitations.md) | Текущие заметки о совместимости и технические ограничения |
| [Дорожная карта](docs/ru/roadmap.md) | Исследуемые направления и возможные улучшения |

## Безопасность

Безопасность — важная цель проекта. В [SECURITY.ru.md](SECURITY.ru.md) описаны модель угроз, уже реализованные меры защиты, известные пробелы и порядок сообщения об уязвимостях. Эталонная версия — на английском: [SECURITY.md](SECURITY.md).

## Участие в разработке

Kyanite разрабатывается открыто. [Руководство по разработке](docs/ru/development.md) объясняет, как собрать проект и с чего начать.
