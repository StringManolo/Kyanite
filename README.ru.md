🇺🇸 English | [🇪🇸 Español](README.es.md) | [🇷🇺 Русский](README.ru.md) | [🇨🇳 简体中文](README.zh-CN.md)

# Kyanite

Kyanite — небольшая Linux-система, которую удобно переносить и использовать. Её основные инструменты написаны на Rust — языке программирования, помогающем избежать многих распространённых ошибок работы с памятью. Тысячи дополнительных программ из репозиториев Debian можно установить одной командой.

![Экран входа Kyanite](docs/ru/screenshot.png)
[![Сборка корневой файловой системы Kyanite](https://github.com/StringManolo/Kyanite/actions/workflows/build-rootfs.yml/badge.svg)](https://github.com/StringManolo/Kyanite/actions/workflows/build-rootfs.yml)

## Кратко

- **Компактная:** небольшая базовая система, которую быстро скачать и запустить.
- **Безопасность заложена в основу:** система инициализации, менеджер пакетов, командная оболочка и основные команды написаны на Rust.
- **Много программ:** `kpkg` устанавливает приложения из репозиториев Debian.
- **Привычная среда:** стандартные команды и интерактивная оболочка готовы к работе.
- **Работает как приложение:** не заменяет операционную систему. На Android это обычное приложение, а в Linux система запускается внутри каталога.

Впервые знакомишься с Linux? В [глоссарии](docs/ru/glossary.md) простым языком объясняются технические термины из этого документа.

## Как получить Kyanite

### В браузере

Специальная демонстрационная версия Kyanite, которая запускается прямо в веб-браузере.

[**Попробовать Kyanite в браузере**](https://unkernel-kyanite.netlify.app) · [Документация](docs/ru/unkernel-kyanite.md)

### На Android (самый простой способ)

1. Скачай Kyanite для Android (.apk):
   - [**64-разрядная версия** (большинство телефонов)](https://github.com/StringManolo/KyaniteAndroid/releases/latest/download/Kyanite.apk)
   - [32-разрядная версия (старые телефоны)](https://github.com/StringManolo/KyaniteAndroid/releases/latest/download/kyanite_v7.apk)
2. Открой загруженный файл и установи его (Android может попросить разрешить установку приложений из этого источника).
3. Запусти приложение и на первом экране выбери способ запуска Kyanite.

Не знаешь, какую версию скачать? [Сайт Kyanite](https://stringmanolo.github.io/KyaniteAndroid/en/) подскажет подходящий вариант. Если одна версия не устанавливается, попробуй другую. Подробнее — в [руководстве по Android](docs/ru/android.md). Исходный код: [KyaniteAndroid](https://github.com/StringManolo/KyaniteAndroid).

### В Windows

Запусти Kyanite в VirtualBox, VMware или QEMU либо загрузи обычный ПК с USB-накопителя, подготовленного с помощью Rufus. См. [руководство по Windows](docs/ru/installation.md#windows).

### В Linux

Скачай архив корневой файловой системы со [страницы релизов](https://github.com/StringManolo/Kyanite/releases). Доступны три архитектуры:

- `aarch64` (ARM64)
- `x86_64` (AMD64)
- `armv7` (32-разрядный ARM)

Каждый релиз содержит архив, контрольную сумму SHA256 и подпись, позволяющие проверить подлинность загрузки. Следуй пошаговому [руководству по Linux](docs/ru/installation.md#linux). Также можно использовать [Docker](docs/ru/installation.md#docker).

### В Termux

Запусти Kyanite на телефоне из Termux с помощью proot-distro или QEMU. См. [руководство по Termux](docs/ru/installation.md#termux).

## Первые шаги

После запуска Kyanite попробуй несколько основных команд:

```sh
pwd        # показать текущий каталог
ls         # вывести список файлов в этом каталоге
cd /etc    # перейти в другой каталог
```

Для установки программ используй `kpkg`:

```sh
kpkg update
kpkg add curl
```

Дополнительные примеры есть в [руководстве пользователя](docs/ru/usage.md) и [руководстве по kpkg](docs/ru/kpkg.md).

## Что входит в систему?

| Компонент | Назначение |
| --- | --- |
| `kyanite-init` | Запускает систему и открывает командную оболочку |
| [Brush](https://github.com/reubeno/brush) | Командная оболочка, в которой вводятся команды |
| [uutils coreutils](https://github.com/uutils/coreutils) | Повседневные команды, например `ls` и `cp`, написанные на Rust |
| `kpkg` | Менеджер пакетов: устанавливает и удаляет программы из Debian |
| Среда выполнения glibc | Позволяет запускать программы Debian |
| [kvi](https://github.com/StringManolo/uutils-extra/blob/main/KVI.md) | Лёгкий текстовый редактор в стиле Vim |

Хочешь узнать, как взаимодействуют компоненты? Прочитай [руководство по архитектуре](docs/ru/architecture.md).

## Документация

| Руководство | Содержание |
| --- | --- |
| [Глоссарий](docs/ru/glossary.md) | Технические термины простым языком |
| [Руководство по Android](docs/ru/android.md) | Использование Kyanite на телефоне |
| [Установка](docs/ru/installation.md) | Пошаговая установка на Android, Windows, Linux, Termux и Docker |
| [Образы x86_64](docs/ru/x86_64-images.md) | Дисковые образы для ПК и виртуальных машин (QEMU, VirtualBox, VMware) |
| [Использование](docs/ru/usage.md) | Командная оболочка и настройка |
| [Менеджер пакетов (`kpkg`)](docs/ru/kpkg.md) | Команды, параметры и управление пакетами |
| [Сценарии настройки пакетов](docs/ru/package-hooks.md) | Как Kyanite настраивает пакеты |
| [Архитектура](docs/ru/architecture.md) | Компоненты и устройство системы |
| [UnkernelKyanite](docs/ru/unkernel-kyanite.md) | Запуск Kyanite в браузере: архитектура, сеть Wisp, квоты Cloudflare и ограничения браузера |
| [Разработка](docs/ru/development.md) | Сборка и работа с исходным кодом |
| [Релизы](docs/ru/releases.md) | Версионирование и выпуск релизов |
| [Известные ограничения](docs/ru/limitations.md) | Текущая совместимость и технические ограничения |
| [План развития](docs/ru/roadmap.md) | Направления исследований и возможные будущие улучшения |

## Безопасность

Безопасность — одна из важных целей проекта. В [SECURITY.md](SECURITY.md) описаны модель угроз, реализованные меры защиты, известные пробелы и способы сообщить об уязвимости. Переводы: [Español](SECURITY.es.md), [Русский](SECURITY.ru.md), [简体中文](SECURITY.zh-CN.md).

## Участие в проекте

Kyanite разрабатывается открыто. В [руководстве для разработчиков](docs/ru/development.md) объясняется, как собрать систему и с чего начать.
