# 软件包钩子

Kyanite 用声明式钩子配置软件包，而不执行 Debian 的维护脚本。

钩子描述 `kpkg` 可以在目标系统内执行的有限操作，也可以添加或忽略依赖。

## 位置

系统钩子：

```text
/usr/share/kpkg/hooks/<包名>.hook
```

本地钩子（优先）：

```text
/etc/kpkg/hooks.d/
```

对所有软件包忽略的依赖：

```text
/etc/kpkg/ignore-depends
```

本地钩子会完全替换同一软件包的系统钩子。软件包无法写入这两个目录。

## 格式

先写依赖行，再按阶段分节，每行一个操作。以 `#` 开头的行是注释。

```text
depends ncurses-term
ignore-depends debconf

[post-install]
symlink vim.basic usr/bin/vim

[post-remove]
symlink kvi-wrapper usr/bin/vim
```

阶段有 `pre-install`、`post-install`、`pre-remove`、`post-remove`。

## 支持的操作

操作集合是封闭的：

| 操作 | 参数 |
| --- | --- |
| `mkdir` | `路径 [权限]` |
| `symlink` | `目标 路径`（创建或替换） |
| `link-default` | `目标 路径`（仅当路径不存在） |
| `copy-default` | `来源 路径`（仅当路径不存在） |
| `remove` | `路径`（不删除目录） |
| `chmod` | `权限 路径`（不允许 setuid、setgid、sticky 位） |
| `builtin` | `update-ca-certificates` |

路径相对于系统根目录。钩子不是 Shell 脚本，不能执行其他任何内容。

### 变量

参数中可以使用变量，`kpkg` 按 `--arch` 展开：

| 变量 | 值 |
| --- | --- |
| `${triplet}` | Debian 多架构三元组：`aarch64-linux-gnu`（arm64）、`x86_64-linux-gnu`（amd64）、`arm-linux-gnueabihf`（armhf） |

未知变量或没有对应三元组的架构会使操作失败。这样一个钩子即可适用于所有架构：

```text
[post-install]
mkdir lib/${triplet}
symlink /usr/lib/libc.so.6 lib/${triplet}/libc.so.6
```

## 示例：CA 证书

对 `ca-certificates`，Kyanite 用自带功能生成：

```text
/etc/ssl/certs/ca-certificates.crt
```

`curl` 的钩子把 `ca-certificates` 加为依赖，安装后即有证书可用。

## 用 gcc 编译

`gcc` 只是*推荐* `libc6-dev`，因此它的钩子将其加为依赖。`libc6-dev` 的钩子把 `/lib/<三元组>/libc.so.6` 链接到 `/usr/lib` 中的基础 glibc，因为 `libc6-dev` 提供的链接脚本 `libc.so` 引用该路径。

## 恢复基础命令

部分 Debian 软件包（`findutils`、`grep`、`sed`、`procps`、`tar`、`util-linux`、`xxd`）会替换 Kyanite 通过 `uutils-extra` 提供的命令。卸载时，它们的 `post-remove` 钩子会恢复链接。

## 编辑器命令

`vim` 的钩子在安装后让 `vi`、`vim`、`ex`、`view` 指向 Debian 的 Vim，卸载后指回 `kvi`。

## 重新运行钩子

所有已安装软件包：

```sh
kpkg configure
```

指定软件包：

```sh
kpkg configure curl ca-certificates
```

## 编写钩子

先弄清该软件包的 Debian 维护脚本做了什么，决定 Kyanite 需要哪部分，再用支持的操作或现有 `builtin` 表达。

测试步骤：

1. 在干净的 rootfs 中安装。
2. 检查生成的文件和配置。
3. 再次运行 `kpkg configure`。
4. 卸载并检查是否清理干净。
5. 测试钩子引入的依赖。

实际示例见 [`rootfs-overlay/usr/share/kpkg/hooks/`](../../rootfs-overlay/usr/share/kpkg/hooks/)。
