# x86_64 镜像

Kyanite 还提供可直接使用的 x86_64 磁盘镜像，适用于 PC、虚拟机以及 Windows/Linux 主机。镜像发布在 GitHub 的这个 release 中：[x86_64 images for PC/Windows/Linux, QEMU, VirtualBox, VMware, etc.](https://github.com/StringManolo/Kyanite/releases/tag/qemuTest)。

分步说明（VirtualBox、VMware、QEMU、Rufus 和 U 盘）请参阅[安装指南](installation.md)。

想找的是根文件系统压缩包（`aarch64` / `x86_64` / `armv7`）？请看[安装指南](installation.md)。

> ⚠️ live ISO 中自带的安装程序**尚未在真实硬件上测试**，可能会永久删除你的所有文件。如果你不清楚自己在做什么，请不要运行它。请先备份你的数据。

## 我需要哪个文件？

| 我想要…… | 文件 |
|---|---|
| 在 QEMU 中试用 Kyanite | `kyanite-x86_64.img` |
| 使用 VirtualBox | `kyanite-x86_64.vdi` |
| 使用 VMware | `kyanite-x86_64.vmdk` |
| 用 Rufus 写入 U 盘，**不含**固件 | `kyanite-x86_64.img.zip` |
| 为真实 PC 写入 U 盘，**含**固件 | `kyanite-x86_64-hw.img.zip` |
| 常见的 Linux live CD（带安装脚本） | `kyanite-x86_64-hw-live.iso` |

## 两套镜像

| 套装 | 适用于 | 内核 | 固件 | 文件 |
|---|---|---|---|---|
| **VM** | VirtualBox、VMware、QEMU | Alpine `lts`（或 `virt`，仅适用于虚拟机的较小内核） | 无 | `.img`、`.vdi`、`.vmdk`、live ISO |
| **Hardware** | 真实 PC | Alpine `lts` | 含 `linux-firmware` | `-hw.img`、`-hw-live.iso` |

两套镜像都支持 BIOS 和 UEFI 启动，启动时会加载所检测到硬件的驱动，并可在 GRUB 菜单中选择控制台键盘布局（es、de、fr、it、gb、pt、br-abnt2）。live ISO 带有安装程序。

在 QEMU 中请使用 `-cpu max`：默认的 CPU 型号缺少某些程序所需的指令（例如编辑器）。

## 你会看到什么

这是 Kyanite 在 QEMU 中启动的样子：先是 GRUB 菜单，然后是系统。

<img width="720" height="391" alt="Kyanite GRUB menu in QEMU" src="https://github.com/user-attachments/assets/032289ef-c50f-4e2f-b491-79b66ea7fecb" />

<img width="720" height="395" alt="Kyanite booting in QEMU" src="https://github.com/user-attachments/assets/5f5197f0-e16f-4dba-b45b-0e99b841d2ba" />

## 为什么 Rufus 镜像放在 zip 中？

镜像放在 zip 中分发，是因为压缩后体积约小 90%：它们包含一个虚拟磁盘，其中有超过 500 MB 的零作为额外存储空间。解压后最多可能占用 1.6 GB。

## 真实硬件（`hw` 镜像）

*hardware* 镜像套装面向真实 PC，并包含 `linux-firmware`。

| 文件 | 说明 |
|---|---|
| `kyanite-x86_64-hw-live.iso` | 带安装程序的 live 系统。用 Rufus 的“DD 镜像”模式（或 balenaEtcher / `dd`）写入 U 盘，然后用 UEFI 或 BIOS 模式从它启动 PC。 |
| `kyanite-x86_64-hw.img` | 同一系统，已安装在磁盘镜像中。用 Rufus 的“DD 镜像”模式写入 U 盘，或将其用作虚拟磁盘。 |

### 启动之前

- **必须关闭 Secure Boot**（引导程序和内核均未签名）。
- 如果看不到 NVMe/SATA 磁盘，请在固件设置中把 SATA 模式从 RAID/Intel RST 改为 AHCI。
- 键盘布局：GRUB 菜单中有“keyboard layout”子菜单（es、de、fr、it、gb、pt、br-abnt2）。

### 从 live 系统安装

运行 `/usr/local/sbin/kyanite-install`。它提供三种方式：

1. **清除整个磁盘**并安装 Kyanite（支持 BIOS 和 UEFI）。
2. **与现有系统并存安装。** 这样可以保留 Windows 和你的数据。需要 2 GiB 空闲空间：
   - 请先在 Windows 中压缩 Windows 分区（磁盘管理）。
   - 如果磁盘使用 BitLocker 加密，请先暂停保护。
   - Kyanite 会获得自己的分区，GRUB 菜单会增加一个“Windows”条目。你也可以在固件的启动菜单中选择 Windows 或 Kyanite。
   - **UEFI + GPT 磁盘：** 复用现有的 EFI 系统分区。请以 UEFI 模式启动 live 系统。
   - **BIOS + MBR 磁盘：** 需要一个空闲的主分区槽位，以及第一个分区之前 1 MiB 的空闲空间。GRUB 会写入 MBR，并链式加载 Windows。请以 BIOS 模式启动 live 系统。
3. **手动。** 你自己用 `cfdisk` 对磁盘分区，然后选择系统分区（将格式化为 ext4），在 UEFI 下还要选择 EFI 系统分区（会被复用）。在使用 GPT 磁盘的 BIOS 系统上，请先创建一个 1 MiB 的“BIOS boot”分区。

目前不提供交换分区和额外的挂载点：Kyanite 的 init 不读取 `/etc/fstab`。

### 网络

有线以太网会在启动时通过 DHCP 自动配置（地址、路由和 DNS）。

| 命令 | 作用 |
|---|---|
| `kyanite-net` | 重试，例如在插入 USB 网络适配器之后 |
| `kyanite-net status` | 显示地址、默认路由和 DNS 服务器 |

内核选项 `kyanite.net=off` 会禁用自动配置。

### 不包含

- Secure Boot 支持。
- Wi-Fi（目前只配置有线以太网）。
- `root` 以外的用户。
- 交换分区和额外的挂载点（init 不读取 `/etc/fstab`）。
