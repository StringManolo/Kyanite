# 架构说明

Kyanite 是一个轻量级 Linux 系统，核心组件用 Rust 编写，并可使用 Debian 软件包。

## 概览

预装的 Rust 组件均静态链接 musl：

- Kyanite init
- `kpkg`
- Brush
- uutils coreutils
- uutils-extra
- KyaniteAuth

rootfs 中还带有 glibc，供动态链接的 Debian 软件包使用。

## 启动顺序

1. 启动器进入 rootfs，通常借助 PRoot。
2. 启动器执行 `/bin/sh`。
3. `/bin/sh` 指向 `/sbin/init`。
4. Kyanite init 配置终端；如果有 KyaniteAuth 和 `/etc/shadow`，先进入 `login`，用户随后得到作为登录 Shell 的 Brush；否则直接启动 Brush。首次交互式启动且没有普通用户时，向导可以创建一个。
5. init 回收孤儿进程，并在 Shell 退出时退出。

当程序调用 `/bin/sh`（`sh -c`、脚本或管道）且 init 不是 PID 1 时，不会开启会话：init 将自身替换为 Brush 并传递参数。

在 Kyanite 环境内部，init 以 PID 1 运行。

## 启动方式

**通过启动器（PRoot、容器）。** 即上述流程，内核由宿主提供。

**从可启动的 x86_64 镜像启动（虚拟机或真机）。**

1. 固件（BIOS 或 UEFI）从 `KYBOOT` 分区启动 GRUB。
2. GRUB 加载 Alpine 内核和 initramfs，并将 ext4 分区 `kyroot` 挂载为根文件系统。
3. 内核以 PID 1 运行 `boot-init`。它执行一次 `hw-setup`（加载驱动、用 DHCP 配置有线网络、设置控制台键盘布局），然后将自身替换为 `kyanite-init`。
4. 之后流程同上。

Live ISO 使用另一个 initramfs：查找启动介质，从 squashfs 加载根文件系统，改动保存在内存中。它还带有安装程序（一个很小的 Alpine 层），可以清空磁盘安装、与 Windows 并存安装，或安装到你指定的分区。

## 主要组件

| 组件 | 职责 |
| --- | --- |
| `kyanite-init` | PID 1、启动 Shell、终端与作业控制、回收孤儿进程 |
| [KyaniteAuth](https://github.com/StringManolo/KyaniteAuth) | 用户和账户：`login`、`su`、`sudo`、`visudo`、`passwd`。新用户的 Shell 配置来自 `/etc/skel` |
| Brush | 交互式 Shell |
| uutils coreutils | 常用命令行工具 |
| [uutils-extra](https://github.com/StringManolo/uutils-extra) | coreutils 没有的工具，如 `find`、`grep`、`sed`、`ps`、`tar`、`file`，合并为一个二进制文件 |
| `kpkg` | 软件包索引、依赖解析、安装与基础系统更新 |
| glibc 运行库 | 支持 Debian 软件包 |
| `kvi` | 来自 [uutils-extra](https://github.com/StringManolo/uutils-extra) 的轻量级 vi 风格编辑器。`vi`、`vim`、`ex`、`view` 通过 `kvi-wrapper` 指向它；安装 Debian 的 `vim` 后改用 Vim |

## musl 与 glibc

Rust 工具静态链接 musl，因此不依赖 glibc。

rootfs 同时包含 glibc 以运行 Debian 软件包，使精简的基础系统也能使用 Debian 丰富的软件生态。

## 软件包安装

`kpkg` 下载 Debian 软件包，校验软件源元数据和软件包哈希，解析依赖，并解压到系统中。

软件包配置由声明式钩子完成，见[软件包钩子](package-hooks.md)。

## 基础系统更新

Kyanite 基础系统的更新独立于 Debian 软件包。GitHub 发布版包含更新所需的文件和清单，更新时会保留你修改过的文件。

见[版本发布](releases.md)和[用 kpkg 更新基础系统](kpkg.md#更新-kyanite-基础系统)。

## 运行模型

Kyanite 以两种形式发布：使用宿主内核的 rootfs，以及自带内核的 x86_64 镜像。平台与隔离方面见[已知限制](limitations.md)和 [SECURITY.zh-CN.md](../../SECURITY.zh-CN.md)。
