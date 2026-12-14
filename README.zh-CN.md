🇺🇸 English | [🇪🇸 Español](README.es.md) | [🇷🇺 Русский](README.ru.md) | [🇨🇳 简体中文](README.zh-CN.md)

# Kyanite

Kyanite 是一个小巧、便于携带和使用的 Linux 系统。它的核心工具使用 Rust 编写；Rust 有助于避免许多常见的内存错误。你只需一条命令，就可以从 Debian 软件仓库安装数千种额外程序。

![Kyanite 登录界面](docs/zh-CN/screenshot.png)
[![构建 Kyanite 根文件系统](https://github.com/StringManolo/Kyanite/actions/workflows/build-rootfs.yml/badge.svg)](https://github.com/StringManolo/Kyanite/actions/workflows/build-rootfs.yml)

## 简介

- **小巧：** 基础系统体积紧凑，下载和启动都很快。
- **从设计上注重安全：** init 系统、软件包管理器、Shell 和基本命令均使用 Rust 编写。
- **软件丰富：** `kpkg` 可以从 Debian 软件仓库安装程序。
- **易于上手：** 提供常见命令和可直接使用的交互式 Shell。
- **可作为应用运行：** 它不会替换你的操作系统。在 Android 上它是一个普通应用；在 Linux 上则运行于一个目录中。

刚开始学习 Linux？[术语表](docs/zh-CN/glossary.md)用通俗语言解释了本文中的技术术语。

## 获取 Kyanite

### 在浏览器中

一个特殊演示版本，可直接在网页浏览器中运行 Kyanite。

[**在浏览器中试用 Kyanite**](https://unkernel-kyanite.netlify.app) · [文档](docs/zh-CN/unkernel-kyanite.md)

### 在 Android 上（最简单）

1. 下载 Android 版 Kyanite（.apk）：
   - [**64 位**（大多数手机）](https://github.com/StringManolo/KyaniteAndroid/releases/latest/download/Kyanite.apk)
   - [32 位（较旧的手机）](https://github.com/StringManolo/KyaniteAndroid/releases/latest/download/kyanite_v7.apk)
2. 打开下载的文件并安装（Android 可能会要求你允许从此来源安装应用）。
3. 打开应用，并在第一个界面选择启动 Kyanite 的方式。

不确定该下载哪个版本？[Kyanite 网站](https://stringmanolo.github.io/KyaniteAndroid/en/)会帮你选择合适的版本。如果其中一个无法安装，可以试试另一个。更多信息请参阅 [Android 指南](docs/zh-CN/android.md)。源代码：[KyaniteAndroid](https://github.com/StringManolo/KyaniteAndroid)。

### 在 Windows 上

可以在 VirtualBox、VMware 或 QEMU 中运行 Kyanite，也可以使用 Rufus 将其写入 U 盘并在实体电脑上启动。请参阅 [Windows 指南](docs/zh-CN/installation.md#windows)。

### 在 Linux 上

从[发布页面](https://github.com/StringManolo/Kyanite/releases)下载根文件系统归档。目前提供三种架构：

- `aarch64`（ARM64）
- `x86_64`（AMD64）
- `armv7`（32 位 ARM）

每个版本都包含归档文件、SHA256 校验和及数字签名，可用于验证下载文件是否真实。请按照 [Linux 指南](docs/zh-CN/installation.md#linux)逐步操作。你也可以使用 [Docker](docs/zh-CN/installation.md#docker)。

### 在 Termux 中

通过 Termux 在手机上运行 Kyanite，可以使用 proot-distro 或 QEMU。请参阅 [Termux 指南](docs/zh-CN/installation.md#termux)。

## 入门

Kyanite 启动后，可以先试试几个基本命令：

```sh
pwd        # 显示当前所在目录
ls         # 列出当前目录中的文件
cd /etc    # 切换到另一个目录
```

安装软件请使用 `kpkg`：

```sh
kpkg update
kpkg add curl
```

更多示例请参阅[使用指南](docs/zh-CN/usage.md)和 [kpkg 指南](docs/zh-CN/kpkg.md)。

## 系统包含什么？

| 组件 | 功能 |
| --- | --- |
| `kyanite-init` | 启动系统并打开 Shell |
| [Brush](https://github.com/reubeno/brush) | Shell：用于输入命令的程序 |
| [uutils coreutils](https://github.com/uutils/coreutils) | 使用 Rust 编写的日常命令，例如 `ls` 和 `cp` |
| `kpkg` | 软件包管理器：安装和删除来自 Debian 的程序 |
| glibc 运行环境 | 让 Debian 程序能够运行 |
| [kvi](https://github.com/StringManolo/uutils-extra/blob/main/KVI.md) | 轻量级 Vim 风格文本编辑器 |

想了解各个部分如何协同工作？请阅读[架构指南](docs/zh-CN/architecture.md)。

## 文档

| 指南 | 内容 |
| --- | --- |
| [术语表](docs/zh-CN/glossary.md) | 用通俗语言解释技术术语 |
| [Android 指南](docs/zh-CN/android.md) | 在手机上使用 Kyanite |
| [安装指南](docs/zh-CN/installation.md) | 在 Android、Windows、Linux、Termux 和 Docker 上逐步安装 |
| [x86_64 镜像](docs/zh-CN/x86_64-images.md) | 适用于 PC 和虚拟机（QEMU、VirtualBox、VMware）的磁盘镜像 |
| [使用指南](docs/zh-CN/usage.md) | Shell 环境与自定义设置 |
| [软件包管理器（`kpkg`）](docs/zh-CN/kpkg.md) | 命令、选项和软件包管理 |
| [软件包钩子](docs/zh-CN/package-hooks.md) | Kyanite 如何配置软件包 |
| [架构](docs/zh-CN/architecture.md) | 系统组件与设计 |
| [UnkernelKyanite](docs/zh-CN/unkernel-kyanite.md) | 在浏览器中运行 Kyanite：架构、Wisp 网络、Cloudflare 配额和浏览器限制 |
| [开发](docs/zh-CN/development.md) | 如何构建并参与源代码开发 |
| [版本发布](docs/zh-CN/releases.md) | 版本管理与发布流程 |
| [已知限制](docs/zh-CN/limitations.md) | 当前兼容性说明和技术限制 |
| [路线图](docs/zh-CN/roadmap.md) | 正在探索的方向和未来可能的改进 |

## 安全

安全是本项目的重要设计目标。[SECURITY.md](SECURITY.md)介绍了威胁模型、现有防护措施、已知不足以及漏洞报告方式。翻译版本：[Español](SECURITY.es.md)、[Русский](SECURITY.ru.md)、[简体中文](SECURITY.zh-CN.md)。

## 参与贡献

Kyanite 以开放方式开发。[开发指南](docs/zh-CN/development.md)介绍了如何构建系统以及从哪里开始。
