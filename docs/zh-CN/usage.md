# 使用指南

介绍 Kyanite 的 Shell 环境和主要的个性化方法。

## 开始会话

`/bin/sh` 指向 `/sbin/init`。init 配置终端，如果有 KyaniteAuth，先进入 `login`，之后启动 Brush 作为交互式登录 Shell。

退出 Shell 时，init 随之退出，会话结束。

## 配置文件

| 路径 | 用途 |
| --- | --- |
| `/etc/profile` | 登录配置；显示 MOTD 并加载 `~/.bashrc` |
| `/root/.bashrc` | 提示符、历史记录、别名和函数 |
| `/etc/update-motd.d/` | 生成欢迎信息的脚本 |
| `/etc/motd` | 可选的固定文字，显示在脚本输出之后 |
| `/etc/kyanite/logo/` | 欢迎信息中的徽标 |
| `/etc/os-release` | 发行版名称和版本 |

新用户会从 `/etc/skel` 获得一份默认配置。

原始文件位于仓库的 [`rootfs-overlay/`](../../rootfs-overlay/)。

## 自定义欢迎信息

`/etc/update-motd.d/` 中的脚本按文件名顺序运行：徽标（`00-logo`）、系统概况（`10-info`）和快捷提示（`90-hints`）。

停用某个脚本但保留文件：

```sh
chmod -x /etc/update-motd.d/00-logo
```

添加固定文字：

```sh
printf '%s\n' '欢迎使用 Kyanite' > /etc/motd
```

让自己登录时不再显示：

```sh
touch ~/.hushlogin
```

设置了 `NO_COLOR` 或 `TERM` 为 `dumb` 时不显示颜色。

这些脚本由 `/bin/brush` 执行，无需 `#!/bin/sh`。

## 自定义徽标

徽标是预先着色的文件 `/etc/kyanite/logo/banner-<宽度>.<truecolor|256>.ans`。脚本会选择终端能容纳的最大一个，上限为 `KYANITE_BANNER_MAX`（默认 24）。不支持 256 色的终端不显示徽标。要换成自己的，替换这些文件或编辑 `/etc/update-motd.d/00-logo`。

## 提示符与历史记录

提示符显示用户、主机、目录、仓库中的 Git 分支，以及失败命令的退出码。历史记录几乎没有上限，每条命令后都会保存。

## 别名与辅助命令

| 命令 | 作用 |
| --- | --- |
| `apk`、`pkg`、`kp`、`kpk` | 等同于 `kpkg` |
| `apt`、`apt-get` | 使用 `apt` 语法的 `kpkg` |
| `update` | `kpkg update && kpkg upgrade` |
| `ll`、`la`、`..`、`...` | 列目录和切换目录的快捷方式 |
| `c`、`cl`、`clear` | 清屏（`cl` 还会列出文件） |
| `q`、`quit` | 退出 |
| `mkcd 目录` | 创建目录并进入 |
| `extract 文件...` | 解压大多数格式 |
| `gacp "说明"` | Git add、commit 和 push |

完整列表见 `/root/.bashrc`。

## 编辑器

`v`、`vi` 和 `vim` 默认打开 [`kvi`](https://github.com/StringManolo/uutils-extra/blob/main/KVI.md)。安装 Debian 的 `vim`（`apt install vim`）后改用 Vim，卸载后恢复 `kvi`。

`kvi` 支持 AI 补全。[发送哪些内容、发往何处](../../SECURITY.zh-CN.md#kvi-的-ai-补全)。

## 缺少的命令

输入一个常见但未安装的命令时，Shell 会告诉你它在哪个软件包里，例如 `kpkg add ncurses-bin`。部分辅助命令需要先安装：

```sh
apt install git curl unzip
```

软件包的安装与管理见 [kpkg 指南](kpkg.md)。

## 环境变量

`HOME`、`USER`、`LOGNAME`、`TERM`、`LANG` 和 `PATH` 通常由启动器设置，具体值随终端和宿主系统而异。
