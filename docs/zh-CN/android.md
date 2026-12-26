# 在 Android 上使用 Kyanite

这是 Kyanite Android 应用的简明介绍。完整和最新的信息见 [KyaniteAndroid 仓库](https://github.com/StringManolo/KyaniteAndroid)。

## 这是什么？

一个内置终端、用来运行 Kyanite 的 Android 应用。它基于 PRoot，不需要特殊权限。Kyanite 系统已包含在应用里。

## 安装

1. 下载最新 APK：[64 位](https://github.com/StringManolo/KyaniteAndroid/releases/latest/download/Kyanite.apk)（大多数手机）或 [32 位](https://github.com/StringManolo/KyaniteAndroid/releases/latest/download/kyanite_v7.apk)（旧手机）。
2. 打开文件并安装。Android 可能会要求你允许安装来自此来源的应用。
3. 更新总是需要你确认，且必须使用与已安装版本相同的密钥签名。

## 首次启动

全新安装时，Kyanite 会自动安装，并以**系统 + 普通**模式启动。可以随时用 ⚙ 按钮更改。

Kyanite 和其他 Linux 一样有用户、用户组和 `sudo`，首次启动向导会帮你创建用户。在 PRoot 下，用户并不构成安全边界。

## 运行方式

| 模式 | 说明 |
| --- | --- |
| **普通** | 改动会在多次会话之间保留。 |
| **临时** | 退出时全部清除。使用磁盘上的临时存储，闪存中仍可能留有残余。 |
| **VM** | 实验性功能。在模拟机器（QEMU）中运行：慢得多，但不向磁盘写入任何内容。32 位版不提供。 |

还可以选择**系统**（你安装的 Kyanite）或 **LiveCD**（应用自带的系统，类似 Live CD）。

## 窗口与键盘

- **全屏**或**悬浮窗**（需要“显示在其他应用上层”权限）。悬浮窗可以移动、缩放、旋转、固定、设为透明和最小化。
- **扩展按键栏**提供 ESC、TAB、CTRL、ALT、方向键等。轻点修饰键生效一次，长按则锁定。
- 在设置中选择配色和字号，双指缩放可调整文字大小。

## 隐私与安全

- PIN 锁。
- 对保存的系统加密。
- 禁止截屏、隐藏通知、清空剪贴板。
- 一键切断应用的网络访问。
- 定时清除数据。

## 防火墙

应用内置基于修改版 PRoot 的防火墙。默认关闭，VM 模式下不可用。

- 控制哪些程序可以联网，还可以按需查看并修改它们的网页流量。
- 在环境内运行的服务器前开放公共端口（[指南](https://github.com/StringManolo/KyaniteAndroid/blob/main/docs/INCOMING.md)）。
- 用 `kyanite-firewall` 命令在脚本中管理规则。

各版本的更新说明见 [Releases](https://github.com/StringManolo/KyaniteAndroid/releases)。

## 桌面

应用内置图形桌面（Openbox、面板、应用商店、文件管理器和声音），无需 Termux:X11。在“设置 > 桌面”中启用。首次使用会安装一些程序，需要联网并等待几分钟。没有 GPU 加速。

## 须知

- PRoot **不是**安全边界。需要更强隔离时请使用 VM 模式。
- Android 12 及以上可能会终止后台进程。如果会话在后台被关闭，请查找“phantom process killer”相关设置。
- 进入系统后，用 `apt`、`apk` 或 `kpkg` 安装软件。见 [kpkg 指南](kpkg.md)。
