🇷🇺 Русский | [🇺🇸 English](README.md) | [🇪🇸 Español](README.es.md) | [🇨🇳 简体中文](README.zh-CN.md)

# Kyanite

Kyanite — это лёгкая Linux-система, написанная на Rust: от init и командной оболочки до менеджера пакетов, учётных записей и повседневных команд. Rust помогает избежать многих распространённых ошибок работы с памятью. [Запускайте её практически где угодно](#как-получить-kyanite): на телефоне, на ПК или в браузере. Любую программу из репозиториев Debian можно установить через `apt` или `apk`.

![Kyanite login screen](docs/screenshot.png)
[![Build Kyanite Rootfs](https://github.com/StringManolo/Kyanite/actions/workflows/build-rootfs.yml/badge.svg)](https://github.com/StringManolo/Kyanite/actions/workflows/build-rootfs.yml)

## Почему Kyanite?

- **Крошечный rootfs:** скачать нужно всего около 11 МБ, а glibc для пакетов Debian уже внутри. Отлично подходит для старых телефонов, систем без root-доступа и лёгких облачных контейнеров.
- **Безопасность заложена в основу:** безопасная работа с памятью, проверка подлинности и [аудит](SECURITY.ru.md#аудит-безопасности).
- **Многопользовательская:** пользователи, группы и `sudo` — как в любом Linux.
- **Графический рабочий стол:** лёгкое окружение, уже входящее в приложение для Android (в разработке).
- **Всё знакомо:** умеете работать в Linux — значит, умеете и в Kyanite.
- **Больше, чем обычный дистрибутив:** Kyanite не только загружается, как любой другой Linux, но и работает без root — приложением на Android или от имени обычного пользователя в другой Linux-системе.

Только знакомитесь с Linux? Все технические термины объясняются в [глоссарии](docs/ru/glossary.md).

## Как получить Kyanite

### В браузере

Сильно урезанная демоверсия с настоящим ядром Linux прямо в браузере. Устанавливать ничего не нужно, но это лишь малая часть возможностей системы.

[**Попробовать Kyanite в браузере**](https://unkernel-kyanite.netlify.app) · [Документация](docs/ru/unkernel-kyanite.md)

### На Android (рекомендуется, root не нужен)

1. Скачайте Kyanite для Android (.apk):
   - [**64-разрядная версия** (для большинства телефонов)](https://github.com/StringManolo/KyaniteAndroid/releases/latest/download/Kyanite.apk)
   - [32-разрядная версия (для старых телефонов)](https://github.com/StringManolo/KyaniteAndroid/releases/latest/download/kyanite_v7.apk)
2. Откройте скачанный файл и установите приложение (Android может попросить разрешить установку из этого источника).
3. Запустите приложение и на первом экране выберите, как запустить Kyanite.

Не знаете, какая версия вам нужна? [Сайт Kyanite](https://stringmanolo.github.io/KyaniteAndroid/en/) подскажет. Есть также [руководство для Android](docs/ru/android.md) и [исходный код](https://github.com/StringManolo/KyaniteAndroid).

### На ПК или в виртуальной машине

Скачайте [образы дисков x86_64](https://github.com/StringManolo/Kyanite/releases/tag/qemuTest) для VirtualBox, VMware или QEMU либо для загрузки настоящего ПК с USB-накопителя. Есть и live CD с установщиком. Подробности — в [руководстве по установке](docs/ru/installation.md#пк-или-виртуальная-машина).

### В Linux (без root)

Скачайте rootfs для `x86_64`, `aarch64` или `armv7` со [страницы релизов](https://github.com/StringManolo/Kyanite/releases) и запустите его через PRoot по [инструкции для Linux](docs/ru/installation.md#linux). Релизы подписаны; можно использовать и [Docker](docs/ru/installation.md#docker). Если нужна полноценная загрузка или виртуальная машина, возьмите [образы дисков](#на-пк-или-в-виртуальной-машине).

### В Termux

Установите Kyanite одним скриптом или запустите его через proot-distro или QEMU. Подробности — в [руководстве для Termux](docs/ru/installation.md#termux).

## Первые шаги

Запустив Kyanite, попробуйте несколько простых команд:

```sh
pwd        # показать текущую папку
ls         # показать файлы в этой папке
cd /etc    # перейти в другую папку
```

Устанавливайте программы так, как вам привычнее:

```sh
apt update && apt install curl
# или
apk update && apk add curl
```

Больше примеров — в [руководстве по использованию](docs/ru/usage.md) и [руководстве по kpkg](docs/ru/kpkg.md).

## Что входит в систему?

| Компонент | Назначение |
| --- | --- |
| Ядро Linux | Есть в образах дисков (из Alpine); с rootfs используется ядро вашей системы |
| `kyanite-init` | Запускает систему и открывает оболочку |
| [Brush](https://github.com/reubeno/brush) | Оболочка — программа, в которой вы вводите команды |
| [uutils coreutils](https://github.com/uutils/coreutils) | Повседневные команды, такие как `ls` и `cp`, написанные на Rust |
| [uutils-extra](https://github.com/StringManolo/uutils-extra) | Другие команды на Rust: `find`, `grep`, `sed`, `ps`, `tar`, `file`, `free` |
| [KyaniteAuth](https://github.com/StringManolo/KyaniteAuth) | Пользователи и учётные записи: `login`, `su`, `sudo`, `visudo` и `passwd` |
| Мастер первого запуска | Помогает создать первого пользователя |
| `kpkg` | Менеджер пакетов: устанавливает и удаляет программы из Debian |
| Библиотеки glibc | Позволяют запускать программы из Debian |
| [kvi](https://github.com/StringManolo/uutils-extra/blob/main/KVI.md) | Лёгкий текстовый редактор: открывается по `vi` или `vim`, пока не установлен Vim |

Хотите узнать, как всё это устроено? Прочитайте [описание архитектуры](docs/ru/architecture.md).

## Рабочий стол (в разработке)

[Kyanite Desktop](https://github.com/StringManolo/KyaniteDesktop) — графическое окружение на базе Openbox с панелью и менеджером обоев, написанными на Rust. Оно уже входит в [KyaniteAndroid](https://github.com/StringManolo/KyaniteAndroid), а позже появится и в самом Kyanite.

![Kyanite Desktop](docs/desktop.jpg)

Также разрабатываются:

- [Kyanite Browser](https://github.com/StringManolo/Kyanite-Browser) — веб-браузер на Rust (альфа-версия).
- [Kyanite Chat](https://github.com/StringManolo/KyaniteChat) — зашифрованный P2P-чат прямо в браузере (бета-версия).

## Документация

| Руководство | О чём оно |
| --- | --- |
| [Глоссарий](docs/ru/glossary.md) | Технические термины простыми словами |
| [Руководство для Android](docs/ru/android.md) | Как пользоваться Kyanite на телефоне |
| [Установка](docs/ru/installation.md) | Пошаговая установка на Android, ПК, виртуальных машинах, Linux, в Termux и Docker |
| [Образы x86_64](docs/ru/x86_64-images.md) | Образы дисков для ПК и виртуальных машин (QEMU, VirtualBox, VMware) |
| [Пользователи и учётные записи](docs/ru/users.md) | Первый запуск, `sudo` и параметры входа |
| [Использование](docs/ru/usage.md) | Окружение оболочки и его настройка |
| [Менеджер пакетов (`kpkg`)](docs/ru/kpkg.md) | Команды, параметры и работа с пакетами |
| [Хуки пакетов](docs/ru/package-hooks.md) | Как Kyanite настраивает пакеты |
| [Архитектура](docs/ru/architecture.md) | Компоненты и устройство системы |
| [Демо в браузере](docs/ru/unkernel-kyanite.md) | Как оно работает и какие у него ограничения |
| [Разработка](docs/ru/development.md) | Сборка и работа с исходным кодом |
| [Релизы](docs/ru/releases.md) | Нумерация версий и порядок выпуска |
| [Известные ограничения](docs/ru/limitations.md) | Текущие замечания о совместимости и технические ограничения |
| [Планы развития](docs/ru/roadmap.md) | Изучаемые идеи и возможные улучшения |

## Безопасность

В [SECURITY.ru.md](SECURITY.ru.md) описаны модель угроз, действующие меры защиты, известные пробелы и порядок сообщения об уязвимостях.

## Участие в проекте

Какой-то пакет не работает? [Создайте issue](https://github.com/StringManolo/Kyanite/issues) — для него сделают патч. Чтобы собрать Kyanite самостоятельно, загляните в [руководство разработчика](docs/ru/development.md).
