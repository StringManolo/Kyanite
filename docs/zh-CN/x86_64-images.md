# x86_64 镜像

适用于 x86_64 电脑和虚拟机的现成磁盘镜像，Windows 和 Linux 用户都能用。发布在 [x86_64 镜像](https://github.com/StringManolo/Kyanite/releases/tag/qemuTest)页面。

VirtualBox、VMware、QEMU、U 盘以及 rootfs（`aarch64`、`x86_64`、`armv7`）的分步说明见[安装指南](installation.md)。

## 我需要哪个文件？

| 我想…… | 文件 |
|---|---|
| 在 QEMU 中试用 | `kyanite-x86_64.img.zip`（先解压） |
| 使用 VirtualBox | `kyanite-x86_64.vdi` |
| 使用 VMware | `kyanite-x86_64.vmdk` |
| 用 Rufus 制作**不含**固件的 U 盘 | `kyanite-x86_64.img.zip` |
| 为真机制作**含**固件的 U 盘 | `kyanite-x86_64-hw.img.zip` |
| 常见的带安装脚本的 Live CD | `kyanite-x86_64-hw-live.iso` |

## 两套镜像

| 类别 | 用于 | 内核 | 固件 | 文件 |
|---|---|---|---|---|
| **VM** | VirtualBox、VMware、QEMU | Alpine `lts`（或仅用于虚拟机、更小的 `virt`） | 无 | `.img`、`.vdi`、`.vmdk`、Live ISO |
| **硬件** | 真机 | Alpine `lts` | 含 `linux-firmware` | `-hw.img`、`-hw-live.iso` |

两套都支持 BIOS 和 UEFI 启动，启动时加载检测到的硬件驱动，并可在 GRUB 菜单中选择控制台键盘布局（es、de、fr、it、gb、pt、br-abnt2）。Live ISO 带安装程序。

在 QEMU 中请使用 `-cpu max`：默认 CPU 型号缺少某些程序（如编辑器）需要的指令。

## 启动画面

Kyanite 在 QEMU 中启动时，先显示 GRUB 菜单，然后进入系统。

<img width="720" height="391" alt="QEMU 中的 Kyanite GRUB 菜单" src="https://github.com/user-attachments/assets/032289ef-c50f-4e2f-b491-79b66ea7fecb" />

<img width="720" height="395" alt="Kyanite 在 QEMU 中启动" src="https://github.com/user-attachments/assets/5f5197f0-e16f-4dba-b45b-0e99b841d2ba" />

## 为什么 Rufus 镜像是 zip 格式？

压缩后体积约小 90%：虚拟磁盘中有 500 MB 以上用作额外空间的零。解压后最大可达 1.6 GB。

## 真机（`hw` 镜像）

用于实体电脑，包含 `linux-firmware`。

| 文件 | 说明 |
|---|---|
| `kyanite-x86_64-hw-live.iso` | 带安装程序的 Live 系统。用 Rufus 的“DD 镜像”模式（或 balenaEtcher、`dd`）写入 U 盘，以 UEFI 或 BIOS 模式启动。 |
| `kyanite-x86_64-hw.img` | 已安装好系统的磁盘镜像。用“DD 镜像”模式写入 U 盘，或用作虚拟磁盘。 |

### 启动前

- **必须关闭 Secure Boot**：引导程序和内核未签名。
- 如果看不到 NVMe 或 SATA 磁盘，在固件设置中将 SATA 模式从 RAID/Intel RST 改为 AHCI。
- 键盘布局在 GRUB 的“keyboard layout”子菜单中选择。

### 从 Live 系统安装

运行 `/usr/local/sbin/kyanite-install`，有三个选项：

1. **清空整个磁盘**并安装 Kyanite（BIOS 和 UEFI）。
2. **与现有系统并存安装。** 保留 Windows 和数据，需要 2 GiB 空闲空间：
   - 先在 Windows 的“磁盘管理”中压缩 Windows 分区。
   - 如果磁盘用 BitLocker 加密，先暂停它。
   - Kyanite 使用独立分区，GRUB 菜单会增加“Windows”项；也可以在固件启动菜单中选择系统。
   - **UEFI + GPT 磁盘：**复用现有 EFI 系统分区，请以 UEFI 模式启动 Live 系统。
   - **BIOS + MBR 磁盘：**需要一个空闲的主分区位置，且第一个分区前有 1 MiB 空间。GRUB 写入 MBR 并链式加载 Windows，请以 BIOS 模式启动。
3. **手动。** 用 `cfdisk` 自行分区，选择系统分区（格式化为 ext4），UEFI 下再选择 EFI 系统分区（复用）。BIOS 配 GPT 磁盘时，先建一个 1 MiB 的“BIOS boot”分区。

暂不提供交换分区和额外挂载点：Kyanite 的 init 不读取 `/etc/fstab`。

### 网络

有线网络在启动时通过 DHCP 自动配置（地址、路由和 DNS）。

| 命令 | 作用 |
|---|---|
| `kyanite-net` | 重新尝试，例如插入 USB 网卡后 |
| `kyanite-net status` | 显示地址、默认路由和 DNS |

内核参数 `kyanite.net=off` 可关闭自动配置。

### Wi-Fi

仅硬件镜像提供（含固件和工具）。启动时自动连接已保存的网络，不拖慢启动。

| 命令 | 作用 |
|---|---|
| `kyanite-wifi scan` | 列出附近网络 |
| `kyanite-wifi connect SSID` | 连接并记住网络；需要时询问密码（`--open` 强制按开放网络处理）。不接受以参数传入密码 |
| `kyanite-wifi list` / `kyanite-wifi forget SSID` | 列出已保存网络 / 忘记某网络 |
| `kyanite-wifi status` | 连接状态和地址 |
| `kyanite-wifi country ES` | 监管国家代码（两个字母），决定可用信道；找不到网络时请设置 |
| `kyanite-wifi start` / `kyanite-wifi stop` | 手动启动或停止连接 |

- 支持开放网络和带密码的 WPA2/WPA3，不支持需要用户名和证书的网络（802.1X）。
- 已保存网络位于 `/etc/kyanite/wifi.conf`，仅 root 可读。Live 系统关闭后会丢失；安装程序会保留本次会话保存的网络。
- 同时连接网线和 Wi-Fi 时优先使用网线。
- 有多个无线网卡时用 `-i 接口名` 指定。
- 内核参数 `kyanite.wifi=off` 可关闭自动连接。
- 脚本中请通过标准输入传递密码：`printf '%s\n' "$PASS" | kyanite-wifi connect SSID`。

### 更新内核

已安装的系统和磁盘镜像可用 `kpkg upgrade` 在系统内更新内核（见 [kpkg](kpkg.md#更新内核)）。旧内核保留在 GRUB 菜单中，以防新内核无法启动。Live ISO 只读：要用更新的内核，请下载新版 ISO。

### 不包含

- Secure Boot 支持。
- 交换分区和额外挂载点。
