# Установка

Kyanite работает на Android, ПК, в виртуальных машинах, в Linux, Termux и Docker. Выберите свой вариант:

| У вас... | Перейдите в раздел |
| --- | --- |
| Телефон на Android (проще всего) | [Android](#android) |
| ПК или виртуальная машина | [ПК или виртуальная машина](#пк-или-виртуальная-машина) |
| Linux без root-доступа | [Linux](#linux) |
| Termux на Android | [Termux](#termux) |
| Docker | [Docker](#docker) |

## Какие есть файлы?

Kyanite публикуется на [странице релизов](https://github.com/StringManolo/Kyanite/releases). Приложение для Android выходит отдельно, в [релизах KyaniteAndroid](https://github.com/StringManolo/KyaniteAndroid/releases/latest).

| Что | Файлы | Для чего |
| --- | --- | --- |
| Rootfs | `kyanite-rootfs-aarch64.tar.xz` (ARM64), `kyanite-rootfs-x86_64.tar.xz` (AMD64), `kyanite-rootfs-armv7.tar.xz` (32-разрядный ARM) | Linux, Termux и Docker. Kyanite работает в обычной папке, без виртуальной машины. |
| Образы дисков x86_64 | `.img`, `.vdi`, `.vmdk`, `.iso` | Виртуальные машины и USB-накопители. См. [образы x86_64](x86_64-images.md). |
| Приложение для Android | `.apk`, 64 и 32 бита | Android |

## Android

Проще всего начать с приложения. Скачайте версию для своего телефона:

- [Kyanite для Android, 64 бита](https://github.com/StringManolo/KyaniteAndroid/releases/latest/download/Kyanite.apk) — для большинства телефонов.
- [Kyanite для Android, 32 бита](https://github.com/StringManolo/KyaniteAndroid/releases/latest/download/kyanite_v7.apk) — для старых телефонов.

Не знаете, какую выбрать? Попробуйте сначала 64-разрядную, а если Android откажется её устанавливать — 32-разрядную. На некоторых телефонах с 64-разрядным процессором стоит 32-разрядный Android, и им нужна вторая. Подсказку даст и [сайт Kyanite](https://stringmanolo.github.io/KyaniteAndroid/en/). В 32-разрядной версии нет режима виртуальной машины.

Подробнее — в [руководстве для Android](android.md) и [репозитории KyaniteAndroid](https://github.com/StringManolo/KyaniteAndroid).

## ПК или виртуальная машина

Kyanite можно запустить в виртуальной машине или загрузить на настоящем ПК с USB-накопителя, какая бы система у вас ни стояла. Файлы лежат в релизе [образов x86_64](https://github.com/StringManolo/Kyanite/releases/tag/qemuTest), а что есть что, объясняется [здесь](x86_64-images.md).

### VirtualBox

1. Скачайте `kyanite-x86_64.vdi` и установите [VirtualBox](https://www.virtualbox.org/).
2. Нажмите **Создать**. Назовите машину `Kyanite`, выберите тип **Linux** и версию **Other Linux (64-bit)**. Если мастер предложит автоматическую установку, пропустите её.
3. Выделите не меньше 1024 МБ памяти.
4. На шаге жёсткого диска выберите **Использовать существующий виртуальный жёсткий диск**, нажмите значок папки, затем **Добавить** и выберите `kyanite-x86_64.vdi`.
5. Завершите работу мастера, выберите машину и нажмите **Запустить**.

### VMware

1. Скачайте `kyanite-x86_64.vmdk` и установите VMware Workstation или VMware Player.
2. Выберите **File → New Virtual Machine**, затем **Custom (advanced)**.
3. Укажите **I will install the operating system later**. В качестве гостевой системы выберите **Linux** и **Other Linux 64-bit** (название зависит от версии VMware).
4. Выделите не меньше 1 ГБ памяти.
5. Когда программа спросит о диске, выберите **Use an existing virtual disk**, укажите `kyanite-x86_64.vmdk` и, если будет вопрос, сохраните формат.
6. Завершите настройку и нажмите **Power on this virtual machine**.

### QEMU

Скачайте `kyanite-x86_64.img.zip` и распакуйте.

В Linux выполните:

```sh
qemu-system-x86_64 -m 1G -cpu max -drive file=kyanite-x86_64.img,format=raw
```

Если процессор и ядро это поддерживают, добавьте `-enable-kvm` — будет намного быстрее.

В Windows установите QEMU с [официальной страницы загрузки](https://www.qemu.org/download/#windows), откройте PowerShell в папке с образом и выполните:

```powershell
& "C:\Program Files\qemu\qemu-system-x86_64.exe" -m 1G -cpu max -drive file=kyanite-x86_64.img,format=raw
```

Без ускорения работает медленно. При желании включите компонент Windows *Платформа низкоуровневой оболочки Windows* и добавьте к команде `-accel whpx`.

### USB-накопитель из Windows (Rufus)

1. Скачайте `kyanite-x86_64-hw-live.iso` (live-система с установщиком) или `kyanite-x86_64-hw.img.zip` (сначала распакуйте), а также [Rufus](https://rufus.ie/).
2. Вставьте USB-накопитель. **Всё, что на нём есть, будет удалено.**
3. Откройте Rufus. В поле **Устройство** выберите накопитель, нажмите **ВЫБРАТЬ** и укажите файл (для `.img` выберите в окне «Все файлы»).
4. Нажмите **СТАРТ**. Когда Rufus спросит, выберите **режим DD-образа** и подтвердите.
5. Перезагрузите ПК, откройте меню загрузки и загрузитесь с накопителя.

Перед загрузкой настоящего ПК прочитайте про [образы x86_64](x86_64-images.md): Secure Boot должен быть отключён.

### USB-накопитель из Linux

Скачайте `kyanite-x86_64-hw-live.iso` (или `kyanite-x86_64-hw.img.zip` и распакуйте). Запишите файл на накопитель с помощью balenaEtcher или `dd`:

```sh
lsblk                                     # найдите свой накопитель, например /dev/sdX
sudo dd if=kyanite-x86_64-hw-live.iso of=/dev/sdX bs=4M status=progress conv=fsync
```

Замените `/dev/sdX` на свой накопитель. **Всё на нём будет удалено, а ошибка в имени устройства может уничтожить ваши данные.** Перед загрузкой прочитайте про [образы x86_64](x86_64-images.md).

## Linux

### PRoot (без root)

PRoot запускает Kyanite в папке от имени обычного пользователя. Работает в большинстве дистрибутивов Linux (система должна разрешать `ptrace`).

1. Установите `proot` через менеджер пакетов, в Debian или Ubuntu: `sudo apt install proot`.
2. На [странице релизов](https://github.com/StringManolo/Kyanite/releases) скачайте архив для своей архитектуры:

| Архитектура | Архив |
| --- | --- |
| ARM64 | `kyanite-rootfs-aarch64.tar.xz` |
| AMD64 | `kyanite-rootfs-x86_64.tar.xz` |
| 32-разрядный ARM | `kyanite-rootfs-armv7.tar.xz` |

Скачайте также файлы `.sha256` и `.sha256.sig`.

3. В папке с загрузками проверьте контрольную сумму:

```sh
sha256sum -c kyanite-rootfs-aarch64.tar.xz.sha256
```

Подставьте имя своего файла. Как проверить ещё и подпись Ed25519, описано в разделе о [проверке релизов](../../SECURITY.ru.md#проверка-релизов).

4. Создайте папку и распакуйте архив:

```sh
mkdir kyanite
tar -xpf kyanite-rootfs-aarch64.tar.xz -C kyanite
```

5. Запустите Kyanite. Базовая команда выглядит так:

```sh
proot --kill-on-exit --link2symlink -0 -r kyanite \
  -b /dev -b /proc -b /sys \
  -w /root \
  /usr/bin/env -i \
    HOME=/root USER=root LOGNAME=root \
    TERM=xterm-256color COLORTERM=truecolor LANG=C.UTF-8 \
    PATH=/usr/local/sbin:/usr/local/bin:/usr/sbin:/usr/bin:/sbin:/bin \
    /bin/sh -l
```

В некоторых системах могут понадобиться дополнительные привязки каталогов.

Чтобы загрузить Kyanite как полноценную систему, см. [ПК или виртуальная машина](#пк-или-виртуальная-машина).

## Termux

Нужен [Termux](https://termux.dev/), установленный из F-Droid или из релизов Termux на GitHub.

### proot-distro (рекомендуется)

Требуется PRoot-Distro 5 или новее. Быстрее всего воспользоваться скриптом: он скачивает нужный архив, проверяет SHA256, устанавливает Kyanite и создаёт команду `kyanite`.

```sh
pkg update && pkg upgrade
curl -fsSL https://raw.githubusercontent.com/StringManolo/Kyanite/main/install-termux.sh -o install-termux.sh
sh install-termux.sh
```

Затем наберите `kyanite`, чтобы открыть оболочку, или `kyanite КОМАНДА`, чтобы выполнить одну команду.

То же самое по шагам:

```sh
pkg install proot-distro curl
ARCH=aarch64        # на 32-разрядном телефоне укажите armv7
curl -LO https://github.com/StringManolo/Kyanite/releases/latest/download/kyanite-rootfs-$ARCH.tar.xz
curl -LO https://github.com/StringManolo/Kyanite/releases/latest/download/kyanite-rootfs-$ARCH.tar.xz.sha256
sha256sum -c kyanite-rootfs-$ARCH.tar.xz.sha256
proot-distro install ./kyanite-rootfs-$ARCH.tar.xz --name kyanite
proot-distro login kyanite --isolated --fix-low-ports
```

Чтобы создать команду `kyanite` вручную:

```sh
cat > "$PREFIX/bin/kyanite" <<LAUNCHER
#!$PREFIX/bin/sh
if [ "\$#" -eq 0 ]; then
  exec proot-distro login kyanite --isolated --fix-low-ports
else
  exec proot-distro login kyanite --isolated --fix-low-ports -- "\$@"
fi
LAUNCHER
chmod 755 "$PREFIX/bin/kyanite"
```

Удаление: `proot-distro remove kyanite && rm "$PREFIX/bin/kyanite"`.

### QEMU

Экспериментальный и медленный вариант: QEMU эмулирует целый ПК, чтобы запустить образ x86_64.

```sh
pkg install qemu-system-x86-64-headless unzip curl
curl -LO https://github.com/StringManolo/Kyanite/releases/download/qemuTest/kyanite-x86_64.img.zip
unzip kyanite-x86_64.img.zip
qemu-system-x86_64 -m 1G -cpu max -drive file=kyanite-x86_64.img,format=raw -vnc 127.0.0.1:0
```

Откройте на телефоне VNC-клиент и подключитесь к `127.0.0.1:5900`.

Если вместо VNC нужно графическое окно, вот как это настроено у автора:

1. Установите Termux и Termux:X11.
2. Выполните в Termux: `termux-x11 :0 -listen tcp -ac`
3. В [KyaniteAndroid](https://github.com/StringManolo/KyaniteAndroid) с системой Alpine выполните:

```sh
apk add qemu-ui-gtk
unset SDL_VIDEODRIVER
export DISPLAY=127.0.0.1:0
qemu-system-x86_64 -m 1G -cpu max -drive file=kyanite-x86_64.img,format=raw -display gtk -vga std
```

4. Откройте приложение Termux:X11.

## Docker

Экспериментальный вариант. Возьмите архив под свой процессор (`aarch64` для ARM-компьютеров, например Mac на Apple Silicon). Сначала скачайте его и проверьте сумму, как в разделе [Linux](#linux).

```sh
docker import kyanite-rootfs-x86_64.tar.xz kyanite
docker run --rm -it kyanite /bin/sh -l
```

## Что происходит при запуске

`/bin/sh` — это символическая ссылка на `/sbin/init`. Когда запускается `/bin/sh`, init Kyanite открывает сеанс: вы входите в систему и попадаете в оболочку Brush. Если при первом интерактивном запуске обычных пользователей ещё нет, мастер предложит создать пользователя. Когда программа вызывает `sh -c`, запускает скрипт или передаёт команды в `sh`, init отдаёт их прямо Brush, поэтому скрипты ведут себя как ожидается.

Подробнее об оболочке — в [руководстве по использованию](usage.md).
