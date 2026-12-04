# 已知限制与兼容性说明

本页汇总了当前可能影响兼容性或预期行为的实现细节，旨在作为技术参考。

## 运行时与平台

- Kyanite 以两种形式分发：
  - **根文件系统压缩包**（`aarch64`、`x86_64`、`armv7`）。不含内核，使用宿主内核运行，通常通过 PRoot（Android、Termux）或容器。
  - **可启动的 x86_64 镜像**（虚拟机磁盘、硬件磁盘镜像和 live ISO）。包含取自 Alpine 的 Linux 内核和 initramfs（`lts`，虚拟机套装也可用 `virt`），以及 GRUB。参见 [x86_64 镜像](x86_64-images.md)。
- 在可启动镜像中，内核、initramfs 和内核模块位于 Kyanite 基础系统文件之外。`kpkg upgrade` 不会更新它们，需要使用新的镜像。
- 该 rootfs 已通过 [DebianLiveCD4Android](https://github.com/StringManolo/DebianLiveCD4Android) 测试。
- `proot-distro` 和 udocker 仍需进一步测试。
- 在 Android 8 及更高版本上，应用可能无法读取 `/proc` 下的某些文件。启动器可能需要绑定替代文件。

## x86_64 镜像

- 安装程序尚未在真实硬件上测试，它可能会清除整个磁盘。
- 不支持 Secure Boot：引导程序和内核均未签名。
- 目前只会自动配置有线以太网（DHCP），尚不支持 Wi-Fi。
- 只存在 `root` 用户。
- Kyanite 的 init 不读取 `/etc/fstab`，因此没有交换分区和额外的挂载点。
- 镜像基于根文件系统最近一次发布的版本构建，而不是当前提交。

## 包管理器

- `kpkg` 不会执行 Debian 维护者脚本（`preinst`、`postinst`、`prerm`、`postrm`）。需要这些操作的软件包需要 Kyanite 钩子或手动设置。
- `Recommends` 和 `Suggests` 不会自动安装。
- 预装的基础组件通过 Kyanite 发布版更新，而不是通过普通的软件包升级。
- rootfs 中的 glibc 运行时在构建 rootfs 时取自 Debian stable。`kpkg` 视其为已安装且不会更新，因此它只会随 Kyanite 的新发布而变化。

## 证书

原生实现的 `update-ca-certificates` 会生成 `/etc/ssl/certs/ca-certificates.crt`。它不会创建依赖 `CApath` 的应用所使用的 `<hash>.0` 链接。

## Shell 与 init 的行为

`/bin/sh` 指向 Kyanite init 可执行文件。这是当前启动设计的一部分。因此，如果软件包脚本在预期的启动路径之外调用 `/bin/sh`，它可能是在与 init 而不是传统 shell 交互。MOTD 脚本明确使用 `/bin/brush` 运行。

shell 兼容性，以及假定存在传统 `/bin/sh` 的软件包的行为，都是有待进一步测试的方面。

## 安全与隔离

当 Kyanite 通过 PRoot 运行时，它不是虚拟机，也不是独立的内核级安全边界：它与宿主共享内核，并依赖宿主启动器及其配置。可启动的 x86_64 镜像运行自己的内核，但尚未针对恶意环境进行加固或审计。

有关威胁模型、防护措施和安全问题报告方式，请参见 [SECURITY.md](../../SECURITY.md)（英文）。
