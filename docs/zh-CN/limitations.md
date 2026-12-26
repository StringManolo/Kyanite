# 已知限制

可能影响兼容性或与预期不同的地方。

## 运行平台

- Kyanite 以两种形式发布：
  - **rootfs 压缩包**（`aarch64`、`x86_64`、`armv7`）。不含内核，使用宿主内核，通常借助 PRoot（Android、Termux）或容器。
  - **可启动的 x86_64 镜像**（虚拟磁盘、真机磁盘镜像和 Live ISO）。包含来自 Alpine 的内核和 initramfs（`lts`，VM 套件也有 `virt`）以及 GRUB。见 [x86_64 镜像](x86_64-images.md)。
- 镜像中的内核、initramfs 和内核模块不属于基础系统文件。
- rootfs 已通过 [KyaniteAndroid](https://github.com/StringManolo/KyaniteAndroid) 测试。
- Termux 用户可用 `proot-distro` 安装（见[安装指南](installation.md#termux)）。udocker 仍需进一步测试。
- Android 8 及以上，应用可能无法读取 `/proc` 下的部分文件，启动器可能需要用替代文件绑定。

## x86_64 镜像

- 不支持 Secure Boot：引导程序和内核未签名。
- 有线网络自动配置（DHCP）。仅硬件镜像支持 Wi-Fi，且不配置 802.1X 网络。
- Kyanite 的 init 不读取 `/etc/fstab`，因此没有交换分区和额外挂载点。
- 镜像基于最新发布的 rootfs 构建，而非当前提交。

## 包管理器

- `kpkg` 不执行 Debian 维护脚本（`preinst`、`postinst`、`prerm`、`postrm`）。依赖这些脚本的软件包需要 Kyanite 钩子或手动配置。
- 不自动安装 `Recommends` 和 `Suggests`。
- 预装组件随 Kyanite 版本更新，而非通过软件包升级。
- rootfs 中的 glibc 取自构建时的 Debian stable。`kpkg` 视其为已安装且不更新，只随新的 Kyanite 版本变化。

## 证书

自带的 `update-ca-certificates` 生成 `/etc/ssl/certs/ca-certificates.crt`，但不创建依赖 `CApath` 的程序所需的 `<hash>.0` 链接。

## Shell 与 init

`/bin/sh` 指向 Kyanite init。当 init 不是 PID 1 时，它把 `sh -c`、脚本和管道直接交给 Brush。Brush 与其他 Shell 并不完全一致，依赖 `dash` 或 `bash` 特定行为的脚本需要测试。MOTD 脚本由 `/bin/brush` 运行。

## 安全与隔离

在 PRoot 下，Kyanite 既不是虚拟机，也不是独立的内核安全边界：它共享宿主内核，并取决于启动器及其配置。x86_64 镜像运行自己的内核，但尚未针对恶意环境进行加固或审计。

威胁模型和安全问题报告方式见 [SECURITY.zh-CN.md](../../SECURITY.zh-CN.md)。
