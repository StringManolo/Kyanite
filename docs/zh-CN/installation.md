# 安装指南

Kyanite 可以在 Android、电脑、虚拟机、Linux、Termux 和 Docker 上运行。请按你的情况选择：

| 你有…… | 前往 |
| --- | --- |
| Android 手机（最简单） | [Android](#android) |
| 电脑或虚拟机 | [电脑或虚拟机](#电脑或虚拟机) |
| 没有 root 权限的 Linux 系统 | [Linux](#linux) |
| Android 上的 Termux | [Termux](#termux) |
| Docker | [Docker](#docker) |

## 有哪些文件？

Kyanite 发布在 [Releases 页面](https://github.com/StringManolo/Kyanite/releases)。Android 应用单独发布在 [KyaniteAndroid 的 Releases](https://github.com/StringManolo/KyaniteAndroid/releases/latest)。

| 类型 | 文件 | 用途 |
| --- | --- | --- |
| rootfs 压缩包 | `kyanite-rootfs-aarch64.tar.xz`（ARM64）、`kyanite-rootfs-x86_64.tar.xz`（AMD64）、`kyanite-rootfs-armv7.tar.xz`（32 位 ARM） | Linux、Termux 和 Docker。Kyanite 在一个文件夹内运行，无需虚拟机。 |
| x86_64 磁盘镜像 | `.img`、`.vdi`、`.vmdk`、`.iso` | 虚拟机和 U 盘。见 [x86_64 镜像](x86_64-images.md)。 |
| Android 应用 | 64 位和 32 位 `.apk` | Android |

## Android

在 Android 上最简单的方式是安装应用。请下载适合你手机的版本：

- [Kyanite Android 版，64 位](https://github.com/StringManolo/KyaniteAndroid/releases/latest/download/Kyanite.apk)：适用于大多数手机。
- [Kyanite Android 版，32 位](https://github.com/StringManolo/KyaniteAndroid/releases/latest/download/kyanite_v7.apk)：适用于旧手机。

不确定选哪个？先试 64 位版，如果 Android 无法安装，再换 32 位版。有些手机处理器是 64 位，但 Android 系统是 32 位，这时需要 32 位版。[Kyanite 网站](https://stringmanolo.github.io/KyaniteAndroid/en/)也会给出推荐。32 位版不包含虚拟机模式。

更多内容见 [Android 指南](android.md)和 [KyaniteAndroid 仓库](https://github.com/StringManolo/KyaniteAndroid)。

## 电脑或虚拟机

无论你现在用什么系统，都可以在虚拟机里运行 Kyanite，或用 U 盘在真机上启动。文件在 [x86_64 镜像](https://github.com/StringManolo/Kyanite/releases/tag/qemuTest)发布页，各文件的用途见[这里](x86_64-images.md)。

### VirtualBox

1. 下载 `kyanite-x86_64.vdi` 并安装 [VirtualBox](https://www.virtualbox.org/)。
2. 点击**新建**，名称填 `Kyanite`，类型选 **Linux**，版本选 **Other Linux (64-bit)**。如果向导提供无人值守安装，请跳过。
3. 内存至少分配 1024 MB。
4. 在硬盘步骤选择**使用已有的虚拟硬盘文件**，点击文件夹图标，再点**添加**，选中 `kyanite-x86_64.vdi`。
5. 完成向导，选中虚拟机，点击**启动**。

### VMware

1. 下载 `kyanite-x86_64.vmdk`，安装 VMware Workstation 或 VMware Player。
2. 选择 **File → New Virtual Machine**，再选 **Custom (advanced)**。
3. 选择 **I will install the operating system later**。客户机操作系统选 **Linux** 和 **Other Linux 64-bit**（名称随 VMware 版本略有不同）。
4. 内存至少分配 1 GB。
5. 询问磁盘时选择 **Use an existing virtual disk**，选中 `kyanite-x86_64.vmdk`；如有提示，保留原有格式。
6. 完成后点击 **Power on this virtual machine**。

### QEMU

下载 `kyanite-x86_64.img.zip` 并解压。

在 Linux 上运行：

```sh
qemu-system-x86_64 -m 1G -cpu max -drive file=kyanite-x86_64.img,format=raw
```

如果 CPU 和内核支持，加上 `-enable-kvm`，速度会快很多。

在 Windows 上，从[官方下载页](https://www.qemu.org/download/#windows)安装 QEMU，在镜像所在文件夹打开 PowerShell，运行：

```powershell
& "C:\Program Files\qemu\qemu-system-x86_64.exe" -m 1G -cpu max -drive file=kyanite-x86_64.img,format=raw
```

没有硬件加速时会比较慢。可以启用 Windows 的“Windows 虚拟机监控程序平台”功能，并在命令中加上 `-accel whpx`。

### 在 Windows 上制作 U 盘（Rufus）

1. 下载 `kyanite-x86_64-hw-live.iso`（带安装程序的 Live 系统）或 `kyanite-x86_64-hw.img.zip`（需先解压），再下载 [Rufus](https://rufus.ie/)。
2. 插入 U 盘。**U 盘上的所有内容都会被清除。**
3. 打开 Rufus，在**设备**中选择 U 盘，点击**选择**并选中文件（选 `.img` 时，在文件对话框中选“所有文件”）。
4. 点击**开始**。Rufus 询问时选择 **DD 镜像模式**并确认。
5. 重启电脑，打开启动菜单，从 U 盘启动。

在真机上启动前请先阅读 [x86_64 镜像](x86_64-images.md)：必须关闭 Secure Boot。

### 在 Linux 上制作 U 盘

下载 `kyanite-x86_64-hw-live.iso`（或下载 `kyanite-x86_64-hw.img.zip` 并解压），用 balenaEtcher 或 `dd` 写入 U 盘：

```sh
lsblk                                     # 找到你的 U 盘，例如 /dev/sdX
sudo dd if=kyanite-x86_64-hw-live.iso of=/dev/sdX bs=4M status=progress conv=fsync
```

把 `/dev/sdX` 换成你的 U 盘。**其中的内容会全部清除，选错设备可能毁掉你的数据。**启动前请阅读 [x86_64 镜像](x86_64-images.md)。

## Linux

### PRoot（无需 root）

PRoot 让 Kyanite 以普通用户身份在一个文件夹中运行，适用于大多数 Linux 系统（宿主系统须允许 `ptrace`）。

1. 用包管理器安装 `proot`，在 Debian 或 Ubuntu 上运行 `sudo apt install proot`。
2. 在 [Releases 页面](https://github.com/StringManolo/Kyanite/releases)下载对应架构的压缩包：

| 架构 | 压缩包 |
| --- | --- |
| ARM64 | `kyanite-rootfs-aarch64.tar.xz` |
| AMD64 | `kyanite-rootfs-x86_64.tar.xz` |
| 32 位 ARM | `kyanite-rootfs-armv7.tar.xz` |

同时下载对应的 `.sha256` 和 `.sha256.sig` 文件。

3. 在下载目录中校验 SHA256：

```sh
sha256sum -c kyanite-rootfs-aarch64.tar.xz.sha256
```

请换成你下载的文件名。如需同时验证 Ed25519 签名，见[验证发布文件](../../SECURITY.zh-CN.md#验证发布文件)。

4. 创建目录并解压：

```sh
mkdir kyanite
tar -xpf kyanite-rootfs-aarch64.tar.xz -C kyanite
```

5. 启动 Kyanite。基本命令如下：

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

某些宿主环境可能需要额外绑定目录。

如果想把 Kyanite 作为完整系统启动，见[电脑或虚拟机](#电脑或虚拟机)。

## Termux

需要从 F-Droid 或 Termux 的 GitHub Releases 安装 [Termux](https://termux.dev/)。

### proot-distro（推荐）

需要 PRoot-Distro 5 或更新版本。最快的方法是使用安装脚本：它会下载适合手机的压缩包、校验 SHA256、安装 Kyanite 并创建 `kyanite` 命令。

```sh
pkg update && pkg upgrade
curl -fsSL https://raw.githubusercontent.com/StringManolo/Kyanite/main/install-termux.sh -o install-termux.sh
sh install-termux.sh
```

之后输入 `kyanite` 打开 Shell，或用 `kyanite 命令` 执行单条命令。

分步操作：

```sh
pkg install proot-distro curl
ARCH=aarch64        # 32 位手机用 armv7
curl -LO https://github.com/StringManolo/Kyanite/releases/latest/download/kyanite-rootfs-$ARCH.tar.xz
curl -LO https://github.com/StringManolo/Kyanite/releases/latest/download/kyanite-rootfs-$ARCH.tar.xz.sha256
sha256sum -c kyanite-rootfs-$ARCH.tar.xz.sha256
proot-distro install ./kyanite-rootfs-$ARCH.tar.xz --name kyanite
proot-distro login kyanite --isolated --fix-low-ports
```

手动创建 `kyanite` 命令：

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

卸载：`proot-distro remove kyanite && rm "$PREFIX/bin/kyanite"`。

### QEMU

实验性功能，速度较慢：QEMU 要模拟整台电脑来运行 x86_64 镜像。

```sh
pkg install qemu-system-x86-64-headless unzip curl
curl -LO https://github.com/StringManolo/Kyanite/releases/download/qemuTest/kyanite-x86_64.img.zip
unzip kyanite-x86_64.img.zip
qemu-system-x86_64 -m 1G -cpu max -drive file=kyanite-x86_64.img,format=raw -vnc 127.0.0.1:0
```

在手机上打开 VNC 客户端，连接 `127.0.0.1:5900`。

如果想用图形窗口代替 VNC，以下是作者的做法：

1. 安装 Termux 和 Termux:X11。
2. 在 Termux 中运行：`termux-x11 :0 -listen tcp -ac`
3. 在 [KyaniteAndroid](https://github.com/StringManolo/KyaniteAndroid) 的 Alpine 系统中运行：

```sh
apk add qemu-ui-gtk
unset SDL_VIDEODRIVER
export DISPLAY=127.0.0.1:0
qemu-system-x86_64 -m 1G -cpu max -drive file=kyanite-x86_64.img,format=raw -display gtk -vga std
```

4. 打开 Termux:X11 应用。

## Docker

实验性功能。请使用与 CPU 匹配的压缩包（Apple Silicon Mac 等 ARM 电脑用 `aarch64`）。先按 [Linux](#linux) 部分的步骤下载并校验。

```sh
docker import kyanite-rootfs-x86_64.tar.xz kyanite
docker run --rm -it kyanite /bin/sh -l
```

## 启动过程

`/bin/sh` 是指向 `/sbin/init` 的符号链接。启动器运行 `/bin/sh` 时，Kyanite init 会开启一个会话：登录后进入 Brush。首次交互式启动时，如果还没有普通用户，向导会提示你创建。当程序调用 `sh -c`、运行脚本或通过管道向 `sh` 传递命令时，init 会直接交给 Brush，因此脚本能按预期运行。

关于 Shell 的更多内容见[使用指南](usage.md)。
