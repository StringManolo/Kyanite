# kpkg

`kpkg` 是 Kyanite 的包管理器，用 `apk` 风格的命令安装 Debian 软件源中的软件包。它还提供兼容 `apt` 的模式，`apk` 则是 Shell 别名。

## 快速上手

```sh
kpkg update
kpkg search curl
kpkg add curl
kpkg info curl
```

## 命令

| 命令 | 作用 |
| --- | --- |
| `kpkg update` | 下载并校验索引，检查基础系统更新 |
| `kpkg search <关键词>` | 搜索名称和描述 |
| `kpkg add <包>...` | 安装软件包及依赖 |
| `kpkg del <包>...` | 卸载软件包 |
| `kpkg purge <包>...` | 卸载软件包，包括修改过的配置文件 |
| `kpkg autoremove` | 删除不再需要的依赖 |
| `kpkg upgrade` | 应用基础系统更新并升级软件包 |
| `kpkg fix <包>...` | 重新安装以修复 |
| `kpkg info [包]` | 查看软件包信息 |
| `kpkg list [模式]` | 列出可用软件包 |
| `kpkg policy <包>...` | 查看已安装版本和候选版本 |
| `kpkg configure [包]...` | 重新运行配置钩子 |
| `kpkg audit` | 按 SHA256 校验已安装文件 |
| `kpkg cache clean` | 删除已下载的软件包 |
| `kpkg cache size` | 查看缓存大小 |
| `kpkg base` | 查看基础系统版本和待更新信息 |
| `kpkg kernel [status\|upgrade]` | 查看内核状态或更新内核（仅 x86_64 镜像） |
| `kpkg depends <包>...` | 查看依赖 |
| `kpkg rdepends <包>...` | 查看哪些已安装软件包依赖它 |
| `kpkg version` | 列出可升级的软件包 |
| `kpkg clean` | 等同于 `kpkg cache clean` |

`kpkg info` 还支持：

- `-L`：列出文件
- `-W`：查看某路径属于哪个软件包
- `-R`：依赖
- `-r`：反向依赖

查看你所用版本的确切语法：

```sh
kpkg --help
```

## apt 兼容模式

`apt`、`apt-get` 和 `apt-cache` 是指向 `kpkg` 的符号链接。

以这些名称调用，或设置 `KPKG_SYNTAX=apt` 时，会显示 `apt` 风格的帮助，并在改动前请求确认；`-y` 跳过确认。

```sh
apt update
apt install curl
apt remove curl
apt autoremove
apt list --installed
apt show curl
```

`alias apt=kpkg` 之类的别名不会改变程序名。要用别名启用 `apt` 模式：

```sh
alias apt='KPKG_SYNTAX=apt kpkg'
```

## 选项

| 选项 | 作用 |
| --- | --- |
| `-s`、`--simulate` | 只显示将执行的操作 |
| `-f`、`--force` | 覆盖无主或其他包的文件，忽略反向依赖 |
| `-y`、`--yes` | `apt` 模式下不询问确认 |
| `--root <目录>` | 对另一个根目录操作（默认 `/`） |
| `--arch <架构>` | 指定 Debian 架构 |
| `--mirror <url>` | 指定 Debian 镜像源 |
| `--security-mirror <url>` | 指定安全更新镜像源 |
| `--suite <名称>` | 指定 Debian 版本代号（默认 `stable`） |
| `--keyring <文件>` | 使用指定的 OpenPGP 密钥环 |
| `--no-security` | 停用 `<suite>-security` 源 |
| `-V`、`--version` | 显示 `kpkg` 版本 |

设置 `KPKG_DEBUG=1` 可输出 OpenPGP 密钥和签名校验的详细信息。

## 软件源与版本选择

索引由 `stable`、`stable-updates` 和 `stable-security` 构建，每个软件包取最高版本。

元数据用 OpenPGP 校验。下载的软件包在写入最终位置前，会按签名索引核对大小和 SHA256。

依赖解析支持：

- `Pre-Depends`
- `Depends`，包括备选项（`a | b`）和版本约束
- 通过 `Provides` 提供的虚拟包
- `Conflicts` 和 `Breaks`

版本比较采用 `dpkg` 的算法。

## 软件包配置

Kyanite 用声明式钩子配置软件包，见[钩子指南](package-hooks.md)。

## 状态与缓存

状态保存在 `/var/lib/kpkg`，下载的 `.deb` 缓存在 `/var/cache/kpkg/pkgs`。软件包无法写入数据库和钩子目录。锁机制防止两个 `kpkg` 同时运行，中断时自动释放。

基础系统自带的软件包记录在 `/etc/kpkg/assume-installed`，避免重复安装。

## 更新 Kyanite 基础系统

`kpkg update` 查找 GitHub 上最新的合格发布版，`kpkg upgrade` 应用它并升级已安装的软件包。

只考虑 `vX.Y.Z` 格式的标签。以提交哈希或 `git describe` 输出标识的开发版不参与自动更新。

更新程序校验签名和 SHA256，解压到临时目录，按清单应用文件。你修改过的文件会保留，新版本以 `.kyanite-new` 后缀另存。

无法通过普通文件更新完成的改动记录在发布版的 `CHANGELOG` 中。

## 更新内核

在 x86_64 镜像（磁盘镜像和安装后的系统）中，Alpine 内核与 GRUB 放在一起，位于 rootfs 之外，基础系统更新触及不到，由 `kpkg` 单独更新：

```sh
kpkg update          # 提示是否有新内核
kpkg upgrade         # 更新基础系统、内核和软件包
kpkg kernel          # 查看运行中、已安装和旧内核及文件位置
kpkg kernel upgrade  # 只更新内核
```

内核来自滚动发布的 `kernel-updates`，每天基于 Alpine 的 `linux-lts`（或 `linux-virt`，与当前内核一致）构建。先校验用 Kyanite 发布密钥签名的清单，再按签名的 SHA256 核对内核包，并用与软件包相同的加固解压器解压。只安装更新的版本。

磁盘上的变化：

- 新模块放入 `/lib/modules/<版本>`，运行中的内核在重启前保留自己的模块。
- 原内核和 initramfs 保存为 `vmlinuz.old` 和 `initramfs.old`，GRUB 增加 **Kyanite (previous kernel)** 项。新内核无法启动时选它。
- 在此功能之前安装的系统，该项会加入 `grub.cfg`（备份为 `grub.cfg.kpkg-bak`）。
- 更旧的模块目录会被删除。

新内核重启后生效。在 PRoot、Live ISO、使用 `--root` 以及 aarch64 上会跳过内核更新，`kpkg kernel` 会说明原因。启动分区在根文件系统所在磁盘上查找，仅在复制文件时挂载。固件（`linux-firmware`）不在内核更新范围内。
