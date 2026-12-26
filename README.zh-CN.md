🇨🇳 简体中文 | [🇺🇸 English](README.md) | [🇪🇸 Español](README.es.md) | [🇷🇺 Русский](README.ru.md)

# Kyanite

Kyanite 是一个用 Rust 编写的轻量级 Linux 系统，从 init 系统、Shell，到包管理器、用户账户和日常命令，都是如此。Rust 有助于避免许多常见的内存错误。它[几乎在哪里都能运行](#获取-kyanite)：手机、电脑，甚至浏览器。用 `apt` 或 `apk` 就能安装 Debian 软件源里的任何程序。

![Kyanite login screen](docs/screenshot.png)
[![Build Kyanite Rootfs](https://github.com/StringManolo/Kyanite/actions/workflows/build-rootfs.yml/badge.svg)](https://github.com/StringManolo/Kyanite/actions/workflows/build-rootfs.yml)

## 为什么选择 Kyanite？

- **超小的 rootfs：** 下载仅约 11 MB，并自带运行 Debian 软件包所需的 glibc。非常适合旧手机、无 root 环境和轻量级云容器。
- **安全源于设计：** 内存安全、下载经过校验，并通过了[审计](SECURITY.zh-CN.md#安全审计)。
- **多用户：** 用户、用户组和 `sudo`，和其他 Linux 系统一样。
- **图形桌面：** 轻量级桌面环境，Android 应用已内置（开发中）。
- **上手即会：** 会用 Linux，就会用 Kyanite。
- **不只是普通发行版：** 它既能像其他 Linux 一样直接启动，也能在没有 root 权限的情况下运行，比如作为 Android 应用，或由另一个 Linux 系统上的普通用户运行。

刚接触 Linux？本页出现的术语都可以在[术语表](docs/zh-CN/glossary.md)中查到。

## 获取 Kyanite

### 在浏览器中

一个功能非常有限的演示版，在浏览器里运行真正的 Linux 内核。无需安装任何东西，但它只能让你浅尝一下完整系统。

[**在浏览器中试用 Kyanite**](https://unkernel-kyanite.netlify.app) · [说明文档](docs/zh-CN/unkernel-kyanite.md)

### 在 Android 上（推荐，无需 root）

1. 下载 Android 版 Kyanite（.apk）：
   - [**64 位**（适用于大多数手机）](https://github.com/StringManolo/KyaniteAndroid/releases/latest/download/Kyanite.apk)
   - [32 位（适用于旧手机）](https://github.com/StringManolo/KyaniteAndroid/releases/latest/download/kyanite_v7.apk)
2. 打开下载的文件并安装（Android 可能会要求你允许安装来自此来源的应用）。
3. 打开应用，在首个界面选择 Kyanite 的启动方式。

不确定该下载哪个版本？[Kyanite 网站](https://stringmanolo.github.io/KyaniteAndroid/en/)会为你推荐。另请参阅 [Android 指南](docs/zh-CN/android.md)和[源代码](https://github.com/StringManolo/KyaniteAndroid)。

### 在电脑或虚拟机上

下载 [x86_64 磁盘镜像](https://github.com/StringManolo/Kyanite/releases/tag/qemuTest)，可用于 VirtualBox、VMware 或 QEMU，也可以制作 U 盘在真机上启动。另外还提供带安装程序的 Live CD。详见[安装指南](docs/zh-CN/installation.md#电脑或虚拟机)。

### 在 Linux 上（无需 root）

从 [Releases 页面](https://github.com/StringManolo/Kyanite/releases)下载适用于 `x86_64`、`aarch64` 或 `armv7` 的 rootfs，然后按照 [Linux 指南](docs/zh-CN/installation.md#linux)用 PRoot 运行。发布文件带有签名，也可以用 [Docker](docs/zh-CN/installation.md#docker) 运行。如果想完整启动系统或使用虚拟机，请下载[磁盘镜像](#在电脑或虚拟机上)。

### 在 Termux 中

只需一个脚本即可安装 Kyanite，也可以通过 proot-distro 或 QEMU 运行。详见 [Termux 指南](docs/zh-CN/installation.md#termux)。

## 快速上手

Kyanite 运行起来后，可以先试试几个基本命令：

```sh
pwd        # 显示当前所在的目录
ls         # 列出当前目录中的文件
cd /etc    # 切换到其他目录
```

安装软件时，用你熟悉的方式即可：

```sh
apt update && apt install curl
# 或者
apk update && apk add curl
```

更多示例请参阅[使用指南](docs/zh-CN/usage.md)和 [kpkg 指南](docs/zh-CN/kpkg.md)。

## 包含哪些组件？

| 组件 | 作用 |
| --- | --- |
| Linux 内核 | 磁盘镜像自带（来自 Alpine）；rootfs 则使用宿主系统的内核 |
| `kyanite-init` | 启动系统并打开 Shell |
| [Brush](https://github.com/reubeno/brush) | Shell，也就是你输入命令的程序 |
| [uutils coreutils](https://github.com/uutils/coreutils) | 用 Rust 编写的日常命令，如 `ls` 和 `cp` |
| [uutils-extra](https://github.com/StringManolo/uutils-extra) | 更多用 Rust 编写的命令，如 `find`、`grep`、`sed`、`ps`、`tar`、`file` 和 `free` |
| [KyaniteAuth](https://github.com/StringManolo/KyaniteAuth) | 用户和账户管理：`login`、`su`、`sudo`、`visudo` 和 `passwd` |
| 首次启动向导 | 帮你创建第一个用户 |
| `kpkg` | 包管理器，用于安装和卸载 Debian 软件 |
| glibc 运行库 | 让 Debian 程序可以运行 |
| [kvi](https://github.com/StringManolo/uutils-extra/blob/main/KVI.md) | 轻量级文本编辑器；安装 Vim 之前，输入 `vi` 或 `vim` 打开的就是它 |

想了解各部分如何协同工作？请阅读[架构说明](docs/zh-CN/architecture.md)。

## 桌面环境（开发中）

[Kyanite Desktop](https://github.com/StringManolo/KyaniteDesktop) 是基于 Openbox 的图形桌面，配有用 Rust 编写的面板和壁纸管理器。[KyaniteAndroid](https://github.com/StringManolo/KyaniteAndroid) 已经内置它，今后 Kyanite 本身也会包含。

![Kyanite Desktop](docs/desktop.jpg)

同样在开发中的还有：

- [Kyanite Browser](https://github.com/StringManolo/Kyanite-Browser)：用 Rust 编写的网页浏览器（alpha 版）。
- [Kyanite Chat](https://github.com/StringManolo/KyaniteChat)：在浏览器中使用的端到端加密 P2P 聊天工具（beta 版）。

## 文档

| 指南 | 内容 |
| --- | --- |
| [术语表](docs/zh-CN/glossary.md) | 用通俗的语言解释技术术语 |
| [Android 指南](docs/zh-CN/android.md) | 在手机上使用 Kyanite |
| [安装指南](docs/zh-CN/installation.md) | 在 Android、电脑、虚拟机、Linux、Termux 和 Docker 上的分步安装说明 |
| [x86_64 镜像](docs/zh-CN/x86_64-images.md) | 用于电脑和虚拟机（QEMU、VirtualBox、VMware）的磁盘镜像 |
| [用户和账户](docs/zh-CN/users.md) | 首次启动、`sudo` 和登录选项 |
| [使用指南](docs/zh-CN/usage.md) | Shell 环境及个性化设置 |
| [包管理器（`kpkg`）](docs/zh-CN/kpkg.md) | 命令、选项和软件包管理 |
| [软件包钩子](docs/zh-CN/package-hooks.md) | Kyanite 如何配置软件包 |
| [架构说明](docs/zh-CN/architecture.md) | 系统组件与设计 |
| [浏览器演示版](docs/zh-CN/unkernel-kyanite.md) | 工作原理及限制 |
| [开发指南](docs/zh-CN/development.md) | 编译和参与源码开发 |
| [版本发布](docs/zh-CN/releases.md) | 版本号规则和发布流程 |
| [已知限制](docs/zh-CN/limitations.md) | 当前的兼容性说明和技术限制 |
| [路线图](docs/zh-CN/roadmap.md) | 正在探索的方向和可能的改进 |

## 安全

[SECURITY.zh-CN.md](SECURITY.zh-CN.md) 介绍了威胁模型、现有防护措施、已知不足以及漏洞报告方式。

## 参与贡献

遇到无法运行的软件包？[提交 issue](https://github.com/StringManolo/Kyanite/issues)，我们会打补丁修复。想自己编译 Kyanite，请参阅[开发指南](docs/zh-CN/development.md)。
